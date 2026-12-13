; =========================================================================
; camera.asm - One-way horizontal camera scrolling
; Included from mario.asm. No code outside procedures, no ORG in this file.
; =========================================================================

; -------------------------------------------------------------------------
; Procedure : update_camera
; Purpose   : Advance camera_x when Mario passes screen x = 160, clamped
;             to MAX_CAMERA_X, and never scroll left.
; Inputs    : None (reads player_x, updates camera_x)
; Outputs   : Updates camera_x
; Registers : All preserved
; -------------------------------------------------------------------------
update_camera:
    push ax

    mov ax, [player_x]
    cmp ax, 160
    jbe .done
    sub ax, 160
    cmp ax, MAX_CAMERA_X
    jbe .chk_forward
    mov ax, MAX_CAMERA_X
.chk_forward:
    cmp ax, [camera_x]
    jbe .done
    mov [camera_x], ax
.done:
    pop ax
    ret
