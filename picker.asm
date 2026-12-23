 ; Temporary state overlays launch fields. The list occupies cart..workspace
 ; only until Enter copies the chosen name to the start of cart.
pWidth equ 33
pCols equ 34
pTop equ 35
pRows equ 36
pSel equ 37
pMore equ 38
pPage equ 39
pSkip equ 41
pUsed equ 43
pSize equ 45
pPaint equ 46
pBottom equ 47

validChar:
    cp 32
    jr c,pInvalid
    cp 127
    jr nc,pInvalid
    cp "*"
    ret z
    cp "?"
    ret z
    cp 92
    ret z
    cp ":"
    ret
pInvalid:
    xor a
    ret

pickCartridge:
    ; Work in the caller's text window. Leave a gap between columns
    ; and reserve lines before painting so scrolling cannot move the list.
    call #bb69
    ld a,d
    sub h
    cp 15
    jp c,pCancel
    ld (iy+pWidth),a
    ld a,e
    sub l
    cp 15
    jp c,pCancel
pStart:
    ld hl,0
pReload:
    ld (iy+pPage),l
    ld (iy+pPage+1),h
    ld (iy+pSkip),l
    ld (iy+pSkip+1),h
    xor a
    ld (iy+pSel),a
    ld (iy+pMore),a
    call pScan
    ld a,(iy+pRows)
    or a
    jr nz,pLayout
    ; Show the board's actual working directory when nothing was selectable.
    ld hl,pPath
    call send
    call dataPtr
    dec hl
    ld b,120
pPathChar:
    ld a,(hl)
    cp 32
    jr c,pPathEnd
    cp 127
    jr nc,pPathEnd
    inc hl
    push hl
    push bc
    call #bb5d
    pop bc
    pop hl
    djnz pPathChar
pPathEnd:
    ld hl,pEmpty
    call showText
    jp pWait
pLayout:
    ; Prefer a cartridge on this page, but keep folders selectable.
    call cartPtr
    ld b,0
pPrefer:
    ld a,(hl)
    cp ">"
    jr nz,pChosen
pFolderEnd:
    ld a,(hl)
    inc hl
    or a
    jr nz,pFolderEnd
    inc b
    ld a,(iy+pRows)
    cp b
    jr nz,pPrefer
    ld b,0
pChosen:
    ld (iy+pSel),b
    ld (iy+pCols),1
    ld a,(iy+pWidth)
    cp 39
    jr c,pOne
    srl a
    ld c,a
    ld b,(iy+pRows)
    call cartPtr
pMeasure:
    ld d,c
pMeasureChar:
    ld a,(hl)
    inc hl
    or a
    jr z,pFits
    dec d
    jp m,pOne
    jr pMeasureChar
pFits:
    djnz pMeasure
    ld (iy+pCols),2
    ld a,(iy+pRows)
    inc a
    srl a
    jr pReserve
pOne:
    ld a,(iy+pRows)
pReserve:
    push af
    ld b,a
    ld a,13
    call #bb5a
pLine:
    push bc
    ld a,10
    call #bb5a
    pop bc
    djnz pLine
    call #bb78
    ld (iy+pBottom),l
    pop bc
    ld a,l
    sub b
    ld (iy+pTop),a
    xor a
pDrawLoop:
    ld (iy+pPaint),a
    call pRow
    ld a,(iy+pPaint)
    inc a
    cp (iy+pRows)
    jr c,pDrawLoop
    call pBelow
    ld a,(iy+pMore)
    or a
    ld hl,pHint
    jr z,pShowHint
    ld hl,pNextText
pShowHint:
    call showText
    call #bb78
    ld a,(iy+pBottom)
    ld (iy+pBottom),l
    cp l
    jr nz,pWait
    dec (iy+pTop)
pWait:
    ; KM WAIT KEY preserves cursor, Copy and keypad Enter codes.
    ; Joystick directions may also arrive as 8..11. Check physical
    ; Tab (key 68) to distinguish it from joystick right.
    call #bb18
    cp #fc
    jp z,pCancel
    cp 9
    jr nz,pCommand
    ld a,68
    call #bb1e
    jp nz,pStart
    ld a,#f3
pCommand:
    call upper
    cp "Q"
    jp z,pCancel
    cp "R"
    jp z,pStart
    cp 127
    jp z,pParent
    cp "P"
    jr z,pPrev
    cp "N"
    jp z,pNext
    ld c,a
    ld a,(iy+pRows)
    or a
    jp z,pWait
    ld a,c
    cp 13
    jp z,pOpen
    cp #8b
    jp z,pOpen
    cp #e0
    jp z,pOpen
    cp 32
    jp z,pOpen
    ld b,1
    cp 8
    jr z,pUp
    cp #f2
    jr z,pUp
    cp #f3
    jr z,pDown
    ld b,(iy+pCols)
    cp 11
    jr z,pUp
    cp 10
    jr z,pDown
    cp #f0
    jr z,pUp
    cp #f1
    jp nz,pWait
pDown:
    ld a,(iy+pSel)
    add a,b
    cp (iy+pRows)
    jr c,pMove
    ld a,(iy+pRows)
    dec a
    cp (iy+pSel)
    jr z,pNext
    jr pMove
pUp:
    ld a,(iy+pSel)
    sub b
    jr nc,pMove
    xor a
    cp (iy+pSel)
    jr z,pPrev
pMove:
    ld b,(iy+pSel)
    ld (iy+pSel),a
    ld a,b
    call pRow
    ld a,(iy+pSel)
    call pRow
    call pBelow
    jp pWait
pPrev:
    ld l,(iy+pPage)
    ld h,(iy+pPage+1)
    ld a,h
    or l
    jp z,pWait
    dec hl
    jp pReload
pNext:
    ld a,(iy+pMore)
    or a
    jp z,pWait
    ld l,(iy+pPage)
    ld h,(iy+pPage+1)
    inc hl
    jp pReload
pOpen:
    ld a,(iy+pSel)
    call pFind
    ld a,(hl)
    cp ">"
    jr z,pFolder
    push hl
    call cartPtr
    ex de,hl
    pop hl
    ld b,0
pCopy:
    ld a,(hl)
    ld (de),a
    inc hl
    inc de
    inc b
    or a
    jr nz,pCopy
    dec b
    ld (iy+pathLen),b
    ld (iy+dirLen),a
    scf
    ret
pFolder:
    inc hl
    push hl
    ld b,3
pCount:
    inc b
    inc hl
    ld a,(hl)
    or a
    jr nz,pCount
    pop hl
    ld a,b
    ld d,8
    call header
    call stringOut
    call exchange
    jr pChanged
pParent:
    ld hl,pBack
    call send
pChanged:
    cp #ff
    jp nz,pStart
    ld hl,pFailed
    call showText
    jp pStart
pCancel:
    or a
    ret

; Replay the same page boundaries on each rescan. Long names can fill
; the byte budget before all 14 rows are used. Never split a filename.
pScan:
    ld hl,pList
    call send
    call pReset
pRead:
    ld hl,listPacket
    call send
    ld a,(ix+0)
    cp 3
    jr c,pEnd
    call pAccept
    jr nz,pRead
    ld (iy+pSize),b
    ld a,(iy+pRows)
    cp 14
    jr z,pFull
    ld l,(iy+pUsed)
    ld h,(iy+pUsed+1)
    ld e,b
    ld d,0
    add hl,de
    ld de,workspace-cart+1
    or a
    sbc hl,de
    jr c,pStore
pFull:
    ld l,(iy+pSkip)
    ld h,(iy+pSkip+1)
    ld a,h
    or l
    jr nz,pSkipOne
    ld (iy+pMore),1
    ret
pSkipOne:
    dec hl
    ld (iy+pSkip),l
    ld (iy+pSkip+1),h
    call pReset
pStore:
    call cartPtr
    ld e,(iy+pUsed)
    ld d,(iy+pUsed+1)
    add hl,de
    ex de,hl
    ld c,(iy+pSize)
    ld b,0
    add hl,bc
    ld (iy+pUsed),l
    ld (iy+pUsed+1),h
    call dataPtr
    dec hl
    ldir
    inc (iy+pRows)
    jr pRead
pEnd:
    ld l,(iy+pPage)
    ld h,(iy+pPage+1)
    ld e,(iy+pSkip)
    ld d,(iy+pSkip+1)
    or a
    sbc hl,de
    ld (iy+pPage),l
    ld (iy+pPage+1),h
    ret
pReset:
    xor a
    ld (iy+pRows),a
    ld (iy+pUsed),a
    ld (iy+pUsed+1),a
    ret

; Z with B = bytes including terminator. Reject truncated LS replies.
pAccept:
    call dataPtr
    dec hl
    ld b,1
pCheck:
    ld a,(hl)
    or a
    jr z,pSuffix
    cp "/"
    jr z,pReject
    call validChar
    jr z,pReject
    inc hl
    inc b
    ld a,b
    cp 121
    jr c,pCheck
pReject:
    ld a,1
    or a
    ret
pSuffix:
    ld a,(ix+3)
    cp ">"
    jr z,pDirectory
    ld a,b
    cp 6
    jr c,pReject
    ld de,-4
    add hl,de
    ld de,extension
    jp sameName
pDirectory:
    ld a,b
    cp 3
    jr c,pReject
    ld a,(ix+4)
    cp "."
    jr nz,pOK
    ld a,(ix+5)
    or a
    jr z,pReject
    cp "."
    jr nz,pOK
    ld a,(ix+6)
    or a
    jr z,pReject
pOK:
    xor a
    ret
pFind:
    call cartPtr
    or a
    ret z
    ld b,a
pSkipName:
    ld a,(hl)
    inc hl
    or a
    jr nz,pSkipName
    djnz pSkipName
    ret
pBelow:
    ld h,1
    ld l,(iy+pBottom)
    jp #bb75

pRow:
    push af
    ld h,1
    ld b,(iy+pWidth)
    ld c,a
    ld a,(iy+pCols)
    cp 2
    jr nz,pPosition
    srl b
    srl c
    jr nc,pPosition
    ld h,b
    inc h
    inc h
pPosition:
    ld a,(iy+pTop)
    add a,c
    ld l,a
    push bc
    call #bb75
    pop bc
    pop af
    push af
    cp (iy+pSel)
    push bc
    call z,pInvert
    pop bc
    pop af
    push af
    call pFind
    call pField
    pop af
    cp (iy+pSel)
    ret nz
pInvert:
    ld a,24
    jp #bb5a

pField:
    ld a,(hl)
    or a
    ret z
    inc hl
    push hl
    push bc
    call #bb5d          ; TXT WR CHAR, names are already printable ASCII
    pop bc
    pop hl
    djnz pField
    ret

; Same unfiltered current-directory request as M4 |LS and Navigator.
; Bare "*" missed /MYCPR games on M4 2.0.8 but worked in CPCSyntaxError
; 0.26.0. See ../PROJECTS.md for the hardware comparison.
pList: db 3,#25,#43,0
pPath: db 2,#13,#43
pBack: db 5,8,#43,"..",0
pNextText: db "N/P Page Q Quit",13,10,0
pEmpty: db 13,10,"No CPRs listed",13,10
pHint: db "Del Up Esc Quit",13,10,0
pFailed: db "Cannot open",13,10,0
