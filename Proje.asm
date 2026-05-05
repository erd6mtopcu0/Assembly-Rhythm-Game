name "ritim_oyunu"

org 100h

jmp basla

hedef_tus       db 'A'
harf_x          db 20 ; Sutun
harf_y          db 12 ; Satir

skor            dw 0
kombo           dw 0

; BIOS saat tick mantigi:
; 1 saniye yaklasik 18 tick kabul edilmistir.
;
; Sure skora gore hesaplanir:
; Skor 0  -> 20 saniye
; Skor 1  -> 19 saniye
; Skor 2  -> 18 saniye
; ...
; Skor 18 -> 2 saniye
; Skor 19 ve sonrasi -> 1 saniye
;
; Tick hesabi:
; sure_tick = saniye * 18

sure_tick       dw 360             ; Baslangic suresi yaklasik 20 saniye
min_sure_tick   dw 18              ; Minimum sure 1 saniye
combo_limit     dw 37              ; Kombo icin maksimum 2 saniye

son_dogru_tick  dw 0
son_dogru_var   db 0

msg_skor        db 'Skor: $'
msg_kombo       db 'Kombo: $'
msg_bosluk      db '   $'

basla:
    mov ah, 00h                    ; Video mod ayarlama fonksiyonu
    mov al, 01h                    ; 40x25 text mode
    int 10h                        ; Video mod interruptini calistirir

yeni_harf_uret:
    mov ah, 00h
    int 1Ah                        ; BIOS saatini oku
    and dx, 0003h                  ; Son 2 biti al, 0-3 arasi deger uret

    cmp dx, 0
    je set_W

    cmp dx, 1
    je set_E

    cmp dx, 2
    je set_R

    mov hedef_tus, 'Q'
    jmp tur_basla

set_W:
    mov hedef_tus, 'W'
    jmp tur_basla

set_E:
    mov hedef_tus, 'E'
    jmp tur_basla

set_R:
    mov hedef_tus, 'R'
    jmp tur_basla

tur_basla:
    ; Skor yazdirma
    mov ah, 02h                    ; Imlec konumlandirma
    mov bh, 00h
    mov dx, 0000h                  ; Satir 0, sutun 0
    int 10h

    mov ah, 09h                    ; String yazdirma
    lea dx, msg_skor
    int 21h

    lea dx, msg_bosluk
    int 21h

    mov ah, 02h
    mov dx, 0006h                  ; Skor sayisinin yazilacagi konum
    int 10h

    mov ax, skor
    call SAYI_YAZDIR

    ; Kombo yazdirma
    mov ah, 02h
    mov bh, 00h
    mov dh, 0
    mov dl, 28
    int 10h

    mov ah, 09h
    lea dx, msg_kombo
    int 21h

    lea dx, msg_bosluk
    int 21h

    mov ah, 02h
    mov dh, 0
    mov dl, 35
    int 10h

    mov ax, kombo
    call SAYI_YAZDIR

    ; Hedef harfi ekrana yazdirma
    mov ah, 02h
    mov bh, 00h
    mov dh, harf_y
    mov dl, harf_x
    int 10h

    mov ah, 02h
    mov dl, hedef_tus
    int 21h

    ; Tur baslangic zamanini al
    call SIMDI_TICK
    mov bx, ax                     ; BX = turun basladigi tick

bekle_tus:
    ; Sure doldu mu kontrol et
    call SIMDI_TICK
    sub ax, bx                     ; AX = gecen tick

    cmp ax, sure_tick
    jae kacirdi                    ; Sure dolduysa kacirdi

    ; Klavyede tus var mi?
    mov ah, 01h
    int 16h
    jz bekle_tus

    ; Tusu oku
    mov ah, 00h
    int 16h

    cmp al, 27                     ; ESC tusu ASCII 27
    je cikis

    ; Kucuk harfi buyuk harfe cevir
    cmp al, 61h                    ; 'a'
    jl harf_kontrol

    cmp al, 7Ah                    ; 'z'
    jg harf_kontrol

    sub al, 20h                    ; Kucuk harfi buyuk harfe cevir

harf_kontrol:
    cmp al, hedef_tus
    je dogru_tus

    jmp yanlis_tus

dogru_tus:
    ; Ekrandaki harfi sil
    mov ah, 02h
    mov bh, 00h
    mov dh, harf_y
    mov dl, harf_x
    int 10h

    mov ah, 02h
    mov dl, ' '
    int 21h

    ; Skor her dogru basta artar
    inc skor

    ; Su anki zamani al
    call SIMDI_TICK
    mov dx, ax                     ; DX = su anki tick

    ; Daha once dogru basilmadiysa kombo yapma
    cmp son_dogru_var, 0
    je combo_yok

    ; Son dogru basistan bu yana kac tick gecti?
    mov ax, dx
    sub ax, son_dogru_tick

    ; 2 saniye icinde basildiysa kombo artar
    cmp ax, combo_limit
    jbe combo_artir

    ; 2 saniyeden fazla surduyse sadece skor artar, kombo sifirlanir
    mov kombo, 0
    jmp combo_guncelle

combo_artir:
    inc kombo

combo_guncelle:
    mov ax, dx
    mov son_dogru_tick, ax
    mov son_dogru_var, 1
    jmp hiz_azalt

combo_yok:
    mov ax, dx
    mov son_dogru_tick, ax
    mov son_dogru_var, 1
    mov kombo, 0

hiz_azalt:
    ; Sureyi skora gore azalt:
    ; sure_saniye = 20 - skor
    ;
    ; Ornek:
    ; Skor 1  -> 19 saniye
    ; Skor 5  -> 15 saniye
    ; Skor 10 -> 10 saniye
    ; Skor 18 -> 2 saniye
    ; Skor 19 ve sonrasi -> 1 saniye

    mov ax, 20
    sub ax, skor                   ; AX = 20 - skor

    ; Eger sonuc 1 veya daha buyukse sureyi hesapla
    cmp ax, 1
    jge sure_hesapla

    ; Sure 1 saniyenin altina dusmesin
    mov ax, 1

sure_hesapla:
    ; AX = saniye
    ; sure_tick = saniye * 18

    mov bx, 18
    mul bx                         ; AX = AX * BX

    mov sure_tick, ax
    jmp yeni_harf_uret

yanlis_tus:
    jmp kacirdi

kacirdi:
    ; Ekrandaki harfi sil
    mov ah, 02h
    mov bh, 00h
    mov dh, harf_y
    mov dl, harf_x
    int 10h

    mov ah, 02h
    mov dl, ' '
    int 21h

    ; Yanlis veya kacirma durumunda kombo bozulur
    mov kombo, 0
    mov son_dogru_var, 0

    jmp yeni_harf_uret

cikis:
    mov ah, 00h
    mov al, 03h                    ; 80x25 text mode
    int 10h

    mov ah, 4Ch
    int 21h

; Su anki BIOS tick degerini AX'e alir
SIMDI_TICK PROC
    mov ah, 00h
    int 1Ah
    mov ax, dx
    ret
SIMDI_TICK ENDP

SAYI_YAZDIR PROC
    push ax
    push bx
    push cx
    push dx

    cmp ax, 0
    jne basla_bolme

    mov ah, 02h
    mov dl, '0'
    int 21h
    jmp son_yazdirma

basla_bolme:
    mov cx, 0
    mov bx, 10

bolme_dongusu:
    mov dx, 0
    div bx
    push dx
    inc cx
    cmp ax, 0
    jne bolme_dongusu

yazdirma_dongusu:
    pop dx
    add dl, '0'
    mov ah, 02h
    int 21h
    loop yazdirma_dongusu

son_yazdirma:
    pop dx
    pop cx
    pop bx
    pop ax
    ret
SAYI_YAZDIR ENDP