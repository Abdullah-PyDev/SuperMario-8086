UpdateCamera:
    ; One-way scrolling camera: follows when screen_x > 160
    push    ax
    mov     ax, [mario_x]
    sub     ax, 160
    cmp     ax, [camera_x]
    jle     .done
    cmp     ax, MAX_CAMERA_X
    jle     .store
    mov     ax, MAX_CAMERA_X
.store:
    mov     [camera_x], ax
.done:
    pop     ax
    ret
