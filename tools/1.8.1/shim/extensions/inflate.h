/* Small raw-DEFLATE decoder (RFC 1951). Input and output sizes are known from
 * the zip directory; returns 1 only when the output is filled exactly. */
#ifndef WF_INFLATE_H
#define WF_INFLATE_H
#include <stdint.h>
#include <string.h>

#define INF_FAST 10
typedef struct { uint16_t count[16], symbol[288], fast[1 << INF_FAST]; } InfHuff;
typedef struct {
    const uint8_t *in, *inEnd;
    uint8_t *out;
    size_t outLen, outPos;
    uint64_t bits;
    int nbits, over; /* over: zero bits handed out past the end of the input */
} Inf;

static void infFill(Inf *s) {
    while (s->nbits <= 48) {
        if (s->in < s->inEnd) s->bits |= (uint64_t)*s->in++ << s->nbits;
        else s->over += 8;
        s->nbits += 8;
    }
}
static uint32_t infBits(Inf *s, int n) {
    uint32_t v;
    if (s->nbits < n) infFill(s);
    v = (uint32_t)(s->bits & (((uint64_t)1 << n) - 1));
    s->bits >>= n;
    s->nbits -= n;
    return v;
}
static int infEnded(const Inf *s) { return s->over > s->nbits; } /* used bits that do not exist */

/* returns 0 when the code lengths are over-subscribed */
static int infBuild(InfHuff *h, const uint8_t *len, int n) {
    uint16_t offs[16], next[16];
    int i, left = 1, code = 0;
    memset(h, 0, sizeof(*h));
    for (i = 0; i < n; i++) h->count[len[i]]++;
    h->count[0] = 0;
    for (i = 1; i < 16; i++) { left = (left << 1) - h->count[i]; if (left < 0) return 0; }
    offs[1] = 0;
    for (i = 1; i < 15; i++) offs[i + 1] = offs[i] + h->count[i];
    for (i = 1; i < 16; i++) { next[i] = (uint16_t)code; code = (code + h->count[i]) << 1; }
    for (i = 0; i < n; i++) {
        int l = len[i], c, r = 0, b;
        if (!l) continue;
        h->symbol[offs[l]++] = (uint16_t)i;
        c = next[l]++;
        if (l > INF_FAST) continue;
        for (b = 0; b < l; b++) r |= ((c >> b) & 1) << (l - 1 - b);
        for (; r < (1 << INF_FAST); r += 1 << l) h->fast[r] = (uint16_t)(l << 12 | i);
    }
    return 1;
}
static int infSym(Inf *s, const InfHuff *h) {
    int code = 0, first = 0, index = 0, l;
    uint16_t f;
    uint64_t b;
    if (s->nbits < 16) infFill(s);
    f = h->fast[s->bits & ((1 << INF_FAST) - 1)];
    if (f) { s->bits >>= f >> 12; s->nbits -= f >> 12; return f & 0xFFF; }
    b = s->bits;
    for (l = 1; l < 16; l++) {
        int count = h->count[l];
        code |= (int)(b & 1);
        b >>= 1;
        if (code - count < first) { s->bits >>= l; s->nbits -= l; return h->symbol[index + (code - first)]; }
        index += count;
        first = (first + count) << 1;
        code <<= 1;
    }
    return -1;
}

static int wf_inflate(const uint8_t *in, size_t inLen, uint8_t *out, size_t outLen) {
    static const uint16_t LB[] = {3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258};
    static const uint8_t LE[] = {0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0};
    static const uint16_t DB[] = {1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577};
    static const uint8_t DE[] = {0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13};
    static const uint8_t ORDER[] = {16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15};
    Inf s;
    InfHuff lit, dist;
    int last;
    memset(&s, 0, sizeof(s));
    s.in = in; s.inEnd = in + inLen; s.out = out; s.outLen = outLen;
    do {
        int type;
        last = (int)infBits(&s, 1);
        type = (int)infBits(&s, 2);
        if (type == 3) return 0;
        if (type == 0) {
            uint32_t n, inv;
            infBits(&s, s.nbits & 7);
            n = infBits(&s, 16);
            inv = infBits(&s, 16);
            if (infEnded(&s) || (n ^ 0xFFFF) != inv || n > s.outLen - s.outPos) return 0;
            while (n--) s.out[s.outPos++] = (uint8_t)infBits(&s, 8);
        } else {
            uint8_t len[320];
            int i;
            if (type == 1) {
                for (i = 0; i < 288; i++) len[i] = i < 144 ? 8 : i < 256 ? 9 : i < 280 ? 7 : 8;
                infBuild(&lit, len, 288);
                memset(len, 5, 30);
                infBuild(&dist, len, 30);
            } else {
                int nl = (int)infBits(&s, 5) + 257, nd = (int)infBits(&s, 5) + 1, nc = (int)infBits(&s, 4) + 4;
                if (nl > 286 || nd > 30) return 0;
                memset(len, 0, sizeof(len));
                for (i = 0; i < nc; i++) len[ORDER[i]] = (uint8_t)infBits(&s, 3);
                if (!infBuild(&lit, len, 19)) return 0;
                for (i = 0; i < nl + nd;) {
                    int sym = infSym(&s, &lit), rep, val = 0;
                    if (sym < 0 || infEnded(&s)) return 0;
                    if (sym < 16) { len[i++] = (uint8_t)sym; continue; }
                    if (sym == 16) { if (!i) return 0; val = len[i - 1]; rep = 3 + (int)infBits(&s, 2); }
                    else if (sym == 17) rep = 3 + (int)infBits(&s, 3);
                    else rep = 11 + (int)infBits(&s, 7);
                    if (i + rep > nl + nd) return 0;
                    while (rep--) len[i++] = (uint8_t)val;
                }
                if (!len[256] || !infBuild(&dist, len + nl, nd) || !infBuild(&lit, len, nl)) return 0;
            }
            for (;;) {
                int sym = infSym(&s, &lit);
                size_t n, d;
                if (sym < 0 || infEnded(&s)) return 0;
                if (sym < 256) { if (s.outPos == s.outLen) return 0; s.out[s.outPos++] = (uint8_t)sym; continue; }
                if (sym == 256) break;
                sym -= 257;
                if (sym > 28) return 0;
                n = LB[sym] + infBits(&s, LE[sym]);
                sym = infSym(&s, &dist);
                if (sym < 0 || sym > 29) return 0;
                d = DB[sym] + infBits(&s, DE[sym]);
                if (d > s.outPos || n > s.outLen - s.outPos) return 0;
                while (n--) { s.out[s.outPos] = s.out[s.outPos - d]; s.outPos++; }
            }
        }
        if (infEnded(&s)) return 0;
    } while (!last);
    return s.outPos == s.outLen;
}
#endif
