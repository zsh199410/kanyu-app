"""Run on explicitly provisioned BF16 CUDA GPU. Never publishes weights."""
import argparse
import json
import hashlib
import importlib.metadata
from pathlib import Path
from verify import POLICY, validate

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--dataset",required=True,type=Path)
    p.add_argument("--output",required=True,type=Path)
    p.add_argument("--smoke",action="store_true",help="Draft pipeline test, never release")
    a=p.parse_args()
    rows,data_receipt=validate(a.dataset,a.smoke)
    if a.output.exists():
        raise SystemExit("Use a fresh output directory")
    import torch
    if not torch.cuda.is_available() or not torch.cuda.is_bf16_supported():
        raise SystemExit("A BF16-capable CUDA GPU is required; no model downloaded")
    from unsloth import FastLanguageModel
    from huggingface_hub import snapshot_download
    from datasets import Dataset
    from transformers import Trainer, TrainingArguments
    from transformers.trainer_utils import set_seed
    from peft import PeftModel
    set_seed(POLICY["training"]["seed"])
    base=POLICY["base"]
    snapshot=snapshot_download(repo_id=base["repository"],revision=base["revision"])
    model,tokenizer=FastLanguageModel.from_pretrained(
        model_name=snapshot,max_seq_length=2048,load_in_4bit=False,
        load_in_16bit=True,full_finetuning=False,dtype=torch.bfloat16)
    # Text-only completion supervision: model prompt and answer are tokenized
    # separately using the official template; labels ignore the prompt.
    if not hasattr(tokenizer,"apply_chat_template"):
        raise RuntimeError("Text-only tokenizer interface unavailable")
    def encode(row):
        messages=row["messages"]
        prefix=tokenizer.apply_chat_template(messages[:2],tokenize=False,
                    add_generation_prompt=True,enable_thinking=False)
        full=tokenizer.apply_chat_template(messages,tokenize=False,
                    add_generation_prompt=False,enable_thinking=False)
        pre=tokenizer(prefix,add_special_tokens=False)["input_ids"]
        all_ids=tokenizer(full,add_special_tokens=False)["input_ids"]
        if all_ids[:len(pre)]!=pre:
            raise RuntimeError("Template prefix mismatch; audit template rather than training incorrect labels")
        if len(all_ids)<=len(pre) or len(all_ids)>2048:
            raise RuntimeError("Missing or oversized answer; no silent truncation")
        return {"input_ids":all_ids,"attention_mask":[1]*len(all_ids),
                "labels":[-100]*len(pre)+all_ids[len(pre):]}
    def collate(batch):
        width=max(len(x["input_ids"]) for x in batch)
        pad=tokenizer.pad_token_id
        if pad is None: pad=tokenizer.eos_token_id
        return {k:torch.tensor([x[k]+[v]*(width-len(x[k])) for x in batch],dtype=torch.long)
                for k,v in (("input_ids",pad),("attention_mask",0),("labels",-100))}
    # Evaluate original model before adapter creation. Eval prompts never train.
    held=[r for r in rows if r["split"]=="eval"]
    def generate(which,net):
        net.eval()
        result=[]
        with torch.inference_mode():
            for row in held:
                prompt=tokenizer.apply_chat_template(row["messages"][:2],tokenize=False,
                              add_generation_prompt=True,enable_thinking=False)
                inputs=tokenizer(prompt,add_special_tokens=False,return_tensors="pt").to(net.device)
                output=net.generate(**inputs,max_new_tokens=384,do_sample=False)
                result.append({"id":row["id"],"domain":row["domain"],
                    "expected":row["messages"][-1]["content"],
                    "output":tokenizer.decode(output[0,inputs["input_ids"].shape[1]:],skip_special_tokens=True)})
        (a.output/(which+".json")).write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding="utf-8")
    a.output.mkdir(parents=True)
    generate("baseline-eval",model)
    model=FastLanguageModel.get_peft_model(model,r=16,lora_alpha=16,lora_dropout=0,bias="none",
        target_modules=["q_proj","k_proj","v_proj","o_proj","gate_proj","up_proj","down_proj"],
        use_gradient_checkpointing="unsloth",random_state=3407,max_seq_length=2048)
    trainable=[name for name,param in model.named_parameters() if param.requires_grad]
    if not trainable or any("visual" in name or "vision" in name for name in trainable):
        raise RuntimeError("Unexpected trainable layers; text-only adapter required")
    model.config.use_cache=False
    trainer=Trainer(model=model,
        args=TrainingArguments(output_dir=str(a.output/"checkpoints"),bf16=True,
            per_device_train_batch_size=1,per_device_eval_batch_size=1,gradient_accumulation_steps=4,
            learning_rate=5e-5,num_train_epochs=2,max_steps=4 if a.smoke else -1,
            warmup_ratio=0.05,logging_steps=1,save_strategy="epoch",eval_strategy="epoch",
            report_to=[],seed=3407,data_seed=3407,remove_unused_columns=False),
        train_dataset=Dataset.from_list([encode(r) for r in rows if r["split"]=="train"]),
        eval_dataset=Dataset.from_list([encode(r) for r in held]),data_collator=collate)
    result=trainer.train()
    model.save_pretrained(str(a.output/"adapter"))
    tokenizer.save_pretrained(str(a.output/"adapter"))
    model.config.use_cache=True
    FastLanguageModel.for_inference(model)
    generate("adapter-eval",model)
    versions={p:importlib.metadata.version(p) for p in ("torch","transformers","peft","unsloth","datasets")}
    receipt={"status":"smoke_only" if a.smoke else "trained_adapter_not_approved",
        "base":base,"dataset":data_receipt,"gpu":torch.cuda.get_device_name(0),
        "versions":versions,"train_metrics":result.metrics,"trainable_parameters":trainable,
        "adapter_sha256":{str(p.relative_to(a.output)):hashlib.sha256(p.read_bytes()).hexdigest()
                          for p in (a.output/"adapter").rglob("*") if p.is_file()},
        "release_approved":False}
    (a.output/"training-receipt.json").write_text(json.dumps(receipt,ensure_ascii=False,indent=2),encoding="utf-8")

if __name__=="__main__":
    main()
