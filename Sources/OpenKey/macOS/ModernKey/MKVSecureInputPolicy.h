//
//  MKVSecureInputPolicy.h
//  MacKeyViet: quyet dinh khi nao canh bao Nhap an toan (Secure Input).
//  Tach rieng, khong phu thuoc AppKit, de test duoc (Tests/SecureInputTests.c).
//

#ifndef MKVSecureInputPolicy_h
#define MKVSecureInputPolicy_h

#include <stdbool.h>

#define MKV_SECURE_ICON_DELAY   4.0    // giay lien tuc truoc khi doi bieu tuong
#define MKV_SECURE_NOTIFY_DELAY 20.0   // giay lien tuc truoc khi gui thong bao (go mat khau thuong ngan hon)

typedef struct {
    double since;      // thoi diem bat dau bi khoa; chi co nghia khi active
    bool active;
    bool warning;      // bieu tuong dang o trang thai canh bao
    bool notified;     // da gui thong bao cho dot nay
} MKVSecureState;

typedef enum {
    MKVSecureNothing = 0,
    MKVSecureShowWarning,
    MKVSecureNotify,
    MKVSecureClear
} MKVSecureAction;

// secure: Nhap an toan dang bat. screenLocked: man hinh dang khoa (luc do bat la binh thuong).
static inline MKVSecureAction MKVSecureStep(MKVSecureState* s, bool secure, bool screenLocked, double now) {
    if (!secure || screenLocked) {
        bool wasWarning = s->warning;
        s->active = s->warning = s->notified = false;
        return wasWarning ? MKVSecureClear : MKVSecureNothing;
    }
    if (!s->active) {
        s->active = true;
        s->since = now;
        return MKVSecureNothing;
    }
    double elapsed = now - s->since;
    if (!s->warning && elapsed >= MKV_SECURE_ICON_DELAY) {
        s->warning = true;
        return MKVSecureShowWarning;
    }
    if (s->warning && !s->notified && elapsed >= MKV_SECURE_NOTIFY_DELAY) {
        s->notified = true;
        return MKVSecureNotify;
    }
    return MKVSecureNothing;
}

#endif
