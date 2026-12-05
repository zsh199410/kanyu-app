#include "xl_gguf.h"
#include "llama.h"
#include <atomic>
#include <mutex>
#include <memory>
#include <filesystem>
#include <cstring>
#include <vector>
#include <new>

struct xl_gguf {
    std::mutex lock;
    std::atomic<bool> cancel{false};
    llama_model *model = nullptr;
    ~xl_gguf() { if (model) llama_model_free(model); }
};
static std::once_flag backend;
static bool aborted(void *data) { return static_cast<xl_gguf*>(data)->cancel.load(); }

xl_gguf *xl_create() {
    try { std::call_once(backend, []{ llama_backend_init(); }); return new xl_gguf(); }
    catch (...) { return nullptr; }
}
void xl_cancel(xl_gguf *r) { if(r) r->cancel.store(true); }
int xl_unload(xl_gguf *r) {
    if (!r) return XL_INVALID;
    std::unique_lock<std::mutex> guard(r->lock, std::try_to_lock);
    if (!guard.owns_lock()) return XL_BUSY;
    if (r->model) llama_model_free(r->model);
    r->model = nullptr;
    return XL_OK;
}
void xl_destroy(xl_gguf *r) { delete r; }
int xl_load(xl_gguf *r, const char *path, uint64_t budget) {
    if (!r || !path || !*path) return XL_INVALID;
    std::unique_lock<std::mutex> guard(r->lock, std::try_to_lock);
    if (!guard.owns_lock()) return XL_BUSY;
    try {
        std::error_code ec;
        const auto st = std::filesystem::symlink_status(path, ec);
        if (ec || !std::filesystem::is_regular_file(st)) return XL_INVALID;
        const uint64_t size = std::filesystem::file_size(path, ec);
        constexpr uint64_t reserve = 256ULL * 1024 * 1024;
        // Initial engineering limit: CPU-only, small models, bounded context.
        // Not a measured iOS memory guarantee.
        if (ec || size < 5 || size > 512ULL*1024*1024 || budget < reserve || size > (budget-reserve)/2) return XL_BUDGET;
        r->cancel.store(false);
        if (r->model) { llama_model_free(r->model); r->model = nullptr; }
        auto params = llama_model_default_params();
        params.n_gpu_layers = 0;
        params.use_mmap = true;
        params.use_mlock = false;
        params.progress_callback = [](float, void *opaque) { return !aborted(opaque); };
        params.progress_callback_user_data = r;
        auto *model = llama_model_load_from_file(path, params);
        if (r->cancel.load()) { if (model) llama_model_free(model); return XL_CANCELLED; }
        if (!model) return XL_LOAD;
        if (llama_model_size(model) > (budget-reserve)/2) { llama_model_free(model); return XL_BUDGET; }
        r->model = model;
        return XL_OK;
    } catch (...) { return XL_LOAD; }
}
int xl_generate(xl_gguf *r, const char *prompt, int max_tokens, xl_text_callback callback, void *user, int *produced) {
    if (produced) *produced = 0;
    if (!r || !prompt || !callback || !produced || max_tokens<1 || max_tokens>128) return XL_INVALID;
    std::unique_lock<std::mutex> guard(r->lock, std::try_to_lock);
    if (!guard.owns_lock()) return XL_BUSY;
    if (!r->model) return XL_LOAD;
    const size_t len = std::strlen(prompt);
    if (len==0 || len>8192) return XL_INVALID;
    r->cancel.store(false);
    try {
        const auto *vocab = llama_model_get_vocab(r->model);
        if (!vocab) return XL_LOAD;
        std::vector<llama_token> tokens(1024);
        int n = llama_tokenize(vocab,prompt,(int32_t)len,tokens.data(),(int32_t)tokens.size(),true,true);
        if (n<=0 || n+max_tokens>1024) return XL_INVALID;
        tokens.resize(n);
        auto cp = llama_context_default_params();
        cp.n_ctx=1024; cp.n_batch=(uint32_t)n; cp.n_ubatch=(uint32_t)n;
        cp.n_threads=2; cp.n_threads_batch=2; cp.offload_kqv=false;
        cp.abort_callback=aborted; cp.abort_callback_data=r;
        std::unique_ptr<llama_context,decltype(&llama_free)> ctx(llama_init_from_model(r->model,cp),llama_free);
        if (!ctx) return XL_LOAD;
        std::unique_ptr<llama_sampler,decltype(&llama_sampler_free)> sampler(llama_sampler_init_greedy(),llama_sampler_free);
        if (!sampler) return XL_LOAD;
        llama_batch batch=llama_batch_get_one(tokens.data(),n);
        llama_token token=0;
        size_t bytes_out=0;
        for(int i=0;i<max_tokens;i++){
            if (r->cancel.load()) return XL_CANCELLED;
            if(llama_decode(ctx.get(),batch)!=0) return r->cancel.load()?XL_CANCELLED:XL_DECODE;
            token=llama_sampler_sample(sampler.get(),ctx.get(),-1);
            if(llama_vocab_is_eog(vocab,token)) break;
            std::vector<char> piece(256);
            int k=llama_token_to_piece(vocab,token,piece.data(),(int32_t)piece.size(),0,false);
            if(k<0) {
                if(k < -8192) return XL_OUTPUT;
                piece.resize((size_t)(-k));
                k=llama_token_to_piece(vocab,token,piece.data(),(int32_t)piece.size(),0,false);
            }
            if(k<0 || (size_t)k>piece.size() || bytes_out+(size_t)k>65536) return XL_OUTPUT;
            if(k>0){callback(piece.data(),(size_t)k,user); bytes_out+=(size_t)k;}
            ++*produced;
            if (r->cancel.load()) return XL_CANCELLED;
            batch=llama_batch_get_one(&token,1);
        }
        return bytes_out && *produced>0 ? XL_OK : XL_EMPTY;
    } catch (...) { return XL_DECODE; }
}
