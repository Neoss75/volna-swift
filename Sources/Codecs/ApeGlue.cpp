// Monkey's Audio (.ape) behind the interface of VolnaCodecs.h.
#include "All.h"
#include "MACLib.h"
#include "CharacterHelper.h"
#include "VolnaCodecs.h"
#include <cstring>
#include <vector>

using namespace APE;

namespace {
struct ApeFile {
    IAPEDecompress *decoder = nullptr;
    int channels = 0, bits = 0, align = 0;
    bool isFloat = false;
    std::vector<unsigned char> buf;
};
}

extern "C" void *volna_ape_open(const char *path, VolnaSoundInfo *info) {
    str_utfn *wide = CAPECharacterHelper::GetUTFNFromUTF8(reinterpret_cast<const str_utf8 *>(path));
    if (!wide) return nullptr;
    int error = 0;
    IAPEDecompress *d = CreateIAPEDecompress(wide, &error, true, false, false);
    delete[] wide;
    if (!d || error != 0) {
        delete d;
        return nullptr;
    }
    auto *f = new ApeFile();
    f->decoder = d;
    f->channels = static_cast<int>(d->GetInfo(IAPEDecompress::APE_INFO_CHANNELS));
    f->bits = static_cast<int>(d->GetInfo(IAPEDecompress::APE_INFO_BITS_PER_SAMPLE));
    f->align = static_cast<int>(d->GetInfo(IAPEDecompress::APE_INFO_BLOCK_ALIGN));
    f->isFloat = (d->GetInfo(IAPEDecompress::APE_INFO_FORMAT_FLAGS) & APE_FORMAT_FLAG_FLOATING_POINT) != 0;
    info->rate = static_cast<int32_t>(d->GetInfo(IAPEDecompress::APE_INFO_SAMPLE_RATE));
    info->channels = f->channels;
    info->bits = f->bits;
    info->frames = d->GetInfo(IAPEDecompress::APE_DECOMPRESS_TOTAL_BLOCKS);
    if (f->align <= 0 || f->channels <= 0 || f->align != f->channels * (f->bits / 8)) {
        delete d;
        delete f;
        return nullptr;
    }
    return f;
}

extern "C" int32_t volna_ape_read(void *h, float *out, int32_t frames) {
    auto *f = static_cast<ApeFile *>(h);
    size_t need = static_cast<size_t>(frames) * static_cast<size_t>(f->align);
    if (f->buf.size() < need) f->buf.resize(need);
    int64 got = 0;
    if (f->decoder->GetData(f->buf.data(), frames, &got) != APE_ERROR_SUCCESS || got <= 0) return 0;
    const unsigned char *b = f->buf.data();
    const size_t total = static_cast<size_t>(got) * static_cast<size_t>(f->channels);
    switch (f->bits) {
        case 8:
            for (size_t i = 0; i < total; i++) out[i] = (static_cast<int>(b[i]) - 128) / 128.0f;
            break;
        case 16:
            for (size_t i = 0; i < total; i++) {
                int16_t v = static_cast<int16_t>(b[2 * i] | (b[2 * i + 1] << 8));
                out[i] = v / 32768.0f;
            }
            break;
        case 24:
            for (size_t i = 0; i < total; i++) {
                int32_t v = (b[3 * i] << 8) | (b[3 * i + 1] << 16) | (b[3 * i + 2] << 24);
                out[i] = static_cast<float>(v >> 8) / 8388608.0f;
            }
            break;
        case 32:
            if (f->isFloat) {
                std::memcpy(out, b, total * sizeof(float));
            } else {
                for (size_t i = 0; i < total; i++) {
                    int32_t v;
                    std::memcpy(&v, b + 4 * i, 4);
                    out[i] = static_cast<float>(v / 2147483648.0);
                }
            }
            break;
        default:
            return 0;
    }
    return static_cast<int32_t>(got);
}

extern "C" void volna_ape_close(void *h) {
    auto *f = static_cast<ApeFile *>(h);
    if (!f) return;
    delete f->decoder;
    delete f;
}
