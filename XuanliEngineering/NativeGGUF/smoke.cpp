#include "xl_gguf.h"
#include <cstdio>
#include <string>
#include <memory>
#include <fstream>
#include <filesystem>
static void capture(const char *p,size_t n,void *u){static_cast<std::string*>(u)->append(p,n);}
struct Stop { xl_gguf *r; std::string out; };
static void stop_after_first(const char *p,size_t n,void *u){auto *s=static_cast<Stop*>(u);s->out.append(p,n);xl_cancel(s->r);}
int main(int argc,char **argv) {
    if(argc!=2)return 2;
    std::unique_ptr<xl_gguf,decltype(&xl_destroy)> r(xl_create(),xl_destroy);
    if(!r)return 3;
    auto require=[](bool ok,const char *name){if(!ok){std::fprintf(stderr,"FAIL %s\n",name);std::exit(1);}std::printf("PASS %s\n",name);};
    const uint64_t budget=768ULL*1024*1024;
    require(xl_load(r.get(),argv[1],1)==XL_BUDGET,"reject low memory budget");
    require(xl_load(r.get(),argv[1],budget)==XL_OK,"real GGUF load");
    const char *p="<|im_start|>user\nWrite a short sentence about the moon.<|im_end|>\n<|im_start|>assistant\n";
    int tokens=0;std::string out;
    require(xl_generate(r.get(),p,32,capture,&out,&tokens)==XL_OK && tokens>0 && !out.empty(),"real C API decode");
    std::printf("generated_tokens=%d\noutput_begin\n%s\noutput_end\n",tokens,out.c_str());
    Stop stop{r.get(),{}};
    require(xl_generate(r.get(),p,32,stop_after_first,&stop,&tokens)==XL_CANCELLED && !stop.out.empty(),"generation cancellation");
    require(xl_unload(r.get())==XL_OK,"unload");
    require(xl_generate(r.get(),p,8,capture,&out,&tokens)==XL_LOAD,"reject use after unload");
    const auto bad=std::filesystem::path(argv[1]).parent_path()/"bad-smoke.gguf";
    {std::ofstream f(bad);f<<"not a model";}
    require(xl_load(r.get(),bad.string().c_str(),budget)==XL_LOAD,"reject corrupt model");
    std::filesystem::remove(bad);
    require(xl_load(r.get(),argv[1],budget)==XL_OK,"reload after failure");
    out.clear();
    require(xl_generate(r.get(),p,16,capture,&out,&tokens)==XL_OK && tokens>0 && !out.empty(),"decode after recovery");
    require(xl_unload(r.get())==XL_OK,"final unload");
    return 0;
}
