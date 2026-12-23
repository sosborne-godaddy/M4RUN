; M4RUN for Amstrad Plus. RASM, standalone background ROM.
; IY points into free BASIC 1.1 RAM only while the command runs.
; IX points to the reply buffer after command lookup.
    org #c000
    db 1,1,0,0
    dw names
    jp initialise
    jp runCart
names:
    db "M4 RU","N"+128
    db "M4RU","N"+128,0

slot equ 32
fd equ 33
pathLen equ 34
dirLen equ 35
targetLen equ 36
targetDir equ 37
recordLen equ 38
gameID equ 39
slotFound equ 43
reply equ 48
cart equ reply+144
target equ cart+120
record equ target+128
backup equ record+128
token equ #7000
tokenBytes equ 139
workspace equ backup+tokenBytes

initialise:
    push hl
    push de
    ld hl,banner
    call showText
    pop de
    pop hl
    scf
    ret

; HL = IY + HL, preserving all other registers.
address:
    push de
    push iy
    pop de
    add hl,de
    pop de
    ret
cartPtr:
    ld hl,cart
    jp address
targetPtr:
    ld hl,target
    jp address
recordPtr:
    ld hl,record
    jp address
backupPtr:
    ld hl,backup
    jp address
dataPtr:
    push ix
    pop hl
    inc hl
    inc hl
    inc hl
    inc hl
    ret

runCart:
    push iy
    push af
    call getSpace
    jr nc,noSpace
    pop af
    call dispatch
    pop iy
    ret
noSpace:
    pop af
    pop iy
    ld hl,msgSpace
    jp showText

; The Plus BASIC 1.1 interpreter is suspended during the RSX. Borrow
; unused bytes below its strings without changing any BASIC pointers.
; Keep clear of the ROM overlays, screen, arrays and boot handoff.
getSpace:
    ld hl,(#b071)       ; last byte below live strings
    ld de,(#ae5e)       ; HIMEM
    ld a,d
    cp #c0
    jr nc,spaceFail
    ex de,hl
    or a
    sbc hl,de
    jr c,spaceFail
    ex de,hl
    ld de,1-workspace
    add hl,de
    jr nc,spaceFail
    ; If the interval would cross the token, fit it below instead.
    ld de,token+tokenBytes
    or a
    sbc hl,de
    add hl,de
    jr nc,spaceFloor
    ld de,token-workspace
    or a
    sbc hl,de
    add hl,de
    jr c,spaceFloor
    ld hl,token-workspace
spaceFloor:
    ld a,h
    cp #40
    jr c,spaceFail
    cp #80
    jr nc,spaceArrays
    push hl
    call #bc0b
    pop hl
    cp #40
    jr z,spaceFail
spaceArrays:
    ld de,(#ae6c)       ; first byte past variables and arrays
    ld a,d
    cp #c0
    jr nc,spaceFail
    inc d               ; leave 256 spare bytes
    push hl
    or a
    sbc hl,de
    pop iy
    ccf
    ret
spaceFail:
    or a
    ret
dispatch:
    or a
    jr nz,hasArgument
    ld (iy+pathLen),a
    jr findBoard
hasArgument:
    cp 1
    jp nz,usage
    ld l,(ix+0)
    ld h,(ix+1)
    ld a,(hl)
    cp 5
    jp c,usage
    cp 120
    jp nc,usage
    ld (iy+pathLen),a
    ld b,a
    inc hl
    ld e,(hl)
    inc hl
    ld d,(hl)
    call cartPtr
    xor a
    ld (iy+dirLen),a
copyName:
    ld a,(de)
    call validChar
    jp z,usage
    ld (hl),a
    inc hl
    inc de
    cp "/"
    jr nz,notSlash
    ld a,(iy+pathLen)
    sub b
    inc a
    ld (iy+dirLen),a
notSlash:
    djnz copyName
    ld (hl),0
    ld a,(iy+pathLen)
    sub (iy+dirLen)
    cp 5
    jp c,usage
    ld de,-4
    add hl,de
    ld de,extension
    call sameName
    jp nz,usage

findBoard:
    ; Find the M4 without claiming CTR or assuming a particular ROM slot.
    ld hl,reply
    call address
    push hl
    ex de,hl
    ld hl,uploadName
    ld bc,5
    ldir
    pop hl
    push iy
    call #bcd4
    pop iy
    jp nc,missingM4
    ld (iy+slot),c
    ld hl,reply
    call address
    push hl
    pop ix
    ld hl,reader
    push iy
    pop de
    ld bc,readerEnd-reader
    ldir
    ld a,(iy+pathLen)
    or a
    jr nz,launch
    call pickCartridge
    jr c,launch
    scf
    ret
launch:
    xor a
    ld (iy+recordLen),a
    call cartPtr
    ld b,(iy+pathLen)
    ld a,#81
    call open
    jp c,cartError
    ld a,20
    call read
    jp nz,badCart
    call dataPtr
    ld de,riff
    ld b,4
    call equal
    jp nz,badCart
    call dataPtr
    ld de,8
    add hl,de
    ld de,firstBank
    ld b,4
    call equal
    jp nz,badCart
    ld b,8
    call equal
    jp nz,ordinary
    ld hl,markerSeek
    call sendHandle
    jp nz,badCart
    ld a,16
    call read
    jp nz,badCart
    call dataPtr
    ld de,magic
    ld b,7
    call equal
    jp nz,ordinary
    ld a,(hl)
    sub 16
    cp 113
    jp nc,badCart
    ld a,(hl)
    ld (iy+recordLen),a
    inc hl
    push iy
    pop de
    push hl
    ld hl,gameID
    add hl,de
    ex de,hl
    pop hl
    ld bc,4
    ldir
    ld de,trailer
    ld b,4
    call equal
    jp nz,badCart
    call close
    jp nz,cartError

    ; Check the central save first, then the older adjacent path. Use
    ; full LS names since a failed real-mode open can be ambiguous.
    call shared
    call listed
    jp z,verify
    call local
    call listed
    jp z,verify
    call shared
    ld hl,makeDir
    call send
    ; Already-existing directory is fine. Never overwrite on creation.
    ld a,#86
    call openTarget
    jp c,createError
    ld b,128
blankLoop:
    push bc
    ld hl,blankPacket
    call sendHandle
    pop bc
    jp nz,badCreate
    djnz blankLoop
    call close
    jp nz,createError
verify:
    ld a,#81
    call openTarget
    jp c,saveError
    call getRecord
    jp nz,badSave
    call dataPtr
    ld a,(hl)
    or a
    jr z,checkFill
    cp #ff
    jr z,checkFill
    push hl
    ld hl,gameID
    call address
    ex de,hl
    pop hl
    ld b,4
    call equal
    jp nz,badSave
    jr keepRecord
checkFill:
    ld b,(iy+recordLen)
checkByte:
    cp (hl)
    jp nz,badSave
    inc hl
    djnz checkByte
keepRecord:
    call recordPtr
    ex de,hl
    call dataPtr
    ld c,(iy+recordLen)
    ld b,0
    ldir
ordinary:
    call close
    jp nz,cartError

    ; Upload the original path, never the save name. Only an affirmative
    ; reply from the board (or emulator) permits booting the flashed image.
    call cartPtr
    ld a,(iy+pathLen)
    add a,3
    ld d,#2f
    call header
    call stringOut
    call exchange
    call dataPtr
    dec hl
    ld de,boardOK
    ld b,boardEnd-boardOK
    call equal
    jr z,uploaded
    call dataPtr
    dec hl
    ld de,emuOK
    ld b,emuEnd-emuOK
    call equal
    jp nz,uploadError
uploaded:
    ld a,(iy+recordLen)
    or a
    jr z,prepareBoot
    ld a,#83
    call openTarget
    jp c,saveError
    call getRecord
    jp nz,badSave
    call recordPtr
    ex de,hl
    call dataPtr
    ld b,(iy+recordLen)
    call equal
    jp nz,badSave
prepareBoot:
    ; Preserve BASIC RAM in case CTRBOOT returns without a reset.
    call backupPtr
    ex de,hl
    ld hl,token
    ld bc,tokenBytes
    ldir
    xor a
    ld (token),a
    ld a,(iy+recordLen)
    or a
    jr z,boot
    ld a,(iy+fd)
    ld (token+4),a
    cpl
    ld (token+5),a
    ld hl,recordLen
    call address
    ld de,token+6
    ld bc,5
    ldir
    call recordPtr
    ld c,(iy+recordLen)
    ldir
    ld hl,#3153
    ld (token+2),hl
    ld hl,#344d
    ld (token),hl
boot:
    ld a,2
    ld d,#2e
    call header
    ld b,#fc
    out (c),c
    ld bc,0
bootWait:
    dec bc
    ld a,b
    or c
    jr nz,bootWait
    call backupPtr
    ld de,token
    ld bc,tokenBytes
    ldir
    ld a,(iy+recordLen)
    or a
    call nz,close
    ld hl,msgBoot
    jp showText

; Build target and retain the prefix length for the LS walk.
shared:
    call targetPtr
    ex de,hl
    ld hl,prefix
    ld bc,7
    ldir
    ld a,7
    ld (iy+targetDir),a
    call cartPtr
    ld c,(iy+dirLen)
    add hl,bc
    ld a,(iy+pathLen)
    sub c
    ld c,a
    add a,7
    ld (iy+targetLen),a
    ld a,c
    jr makeName
local:
    ld a,(iy+dirLen)
    ld (iy+targetDir),a
    ld a,(iy+pathLen)
    ld (iy+targetLen),a
    call targetPtr
    ex de,hl
    call cartPtr
makeName:
    sub 3
    ld c,a
    ld b,0
    ldir
    ld hl,suffix
    ld c,4
    ldir
    ret

listed:
    ld a,(iy+targetDir)
    or a
    jr nz,listedPath
    ld hl,pList
    call send
    jr listedStart
listedPath:
    call targetPtr
    add a,4
    ld d,#25
    call header
    ld b,(iy+targetDir)
prefixLoop:
    ld a,(hl)
    call byteOut
    inc hl
    djnz prefixLoop
    ld a,"*"
    call byteOut
    xor a
    call byteOut
    call exchange
listedStart:
    ld (iy+slotFound),0
nextEntry:
    ld hl,listPacket
    call send
    ld a,(ix+0)
    cp 2
    jr z,listDone
    jp c,saveError
    call targetPtr
    ld c,(iy+targetDir)
    ld b,0
    add hl,bc
    push ix
    pop de
    inc de
    inc de
    inc de
    call sameName
    jr nz,nextEntry
    ld (iy+slotFound),1
    jr nextEntry
listDone:
    ld a,(iy+slotFound)
    dec a
    ret

sameName:
    ld a,(de)
    call upper
    ld c,a
    ld a,(hl)
    call upper
    cp c
    ret nz
    or a
    ret z
    inc hl
    inc de
    jr sameName
upper:
    cp "a"
    ret c
    cp "z"+1
    ret nc
    sub 32
    ret
equal:
    ld a,(de)
    cp (hl)
    ret nz
    inc hl
    inc de
    djnz equal
    ret

; sendHandle inserts the current descriptor on the wire at offset 3.
getRecord:
    ld hl,sizePacket
    call sendHandle
    ld a,(ix+0)
    cp 6
    ret nz
    ld a,(ix+4)
    xor #40
    or (ix+3)
    or (ix+5)
    or (ix+6)
    ret nz
    ld a,(iy+recordLen)
read:
    ld e,a
    ld a,5
    ld d,2
    call header
    ld a,(iy+fd)
    call byteOut
    ld a,e
    call byteOut
    xor a
    call byteOut
    ld a,e
    add a,3
    push af
    call exchange
    jr nz,readFailed
    pop af
    cp (ix+0)
    ret
readFailed:
    pop af
    or a
    ret

openTarget:
    call targetPtr
    ld b,(iy+targetLen)
open:
    ld e,a
    ld a,b
    add a,4
    ld d,1
    call header
    ld a,e
    call byteOut
    call stringOut
    call exchange
    ld a,(ix+0)
    cp 4
    jr nz,failed
    ld a,(ix+4)
    or a
    jr nz,failed
    ld a,(ix+3)
    or a
    jr z,failed
    cp #ff
    jr z,failed
    ld (iy+fd),a
    or a
    ret
failed:
    scf
    ret
close:
    ld hl,closePacket
    jr sendHandle
sendHandle:
    ; Insert the current handle after the command bytes.
    ld a,(hl)
    inc hl
    ld d,(hl)
    inc hl
    inc hl
    ld e,a
    call header
    ld a,(iy+fd)
    call byteOut
    ld a,e
    sub 3
    jr z,exchange
    ld b,a
extra:
    ld a,(hl)
    call byteOut
    inc hl
    djnz extra
    jr exchange
send:
    ld b,(hl)
    inc b
    ld c,0
sendLoop:
    ld a,(hl)
    call byteOut
    inc hl
    djnz sendLoop
exchange:
    ld bc,#fc00
    out (c),c
    jp (iy)
header:
    ld bc,#fe00
    out (c),a
    out (c),d
    ld a,#43
    out (c),a
    ret
stringOut:
    ld a,(hl)
    call byteOut
    inc hl
    or a
    jr nz,stringOut
    ret
byteOut:
    push bc
    ld bc,#fe00
    out (c),a
    pop bc
    ret

; Relocated to IY. Return status flags for commands with a status byte.
reader:
    ld c,(iy+slot)
    call #b90f
    push bc
    ld hl,(#ff02)
    push ix
    pop de
    ld bc,144
    ldir
    pop bc
    call #b918
    ld a,(ix+3)
    or a
    ret
readerEnd:
    assert readerEnd-reader <= slot

badCart:
    call close
cartError:
    ld hl,msgCart
    jr showText
badCreate:
    call close
createError:
    ld hl,msgCreate
    jr showText
badSave:
    call close
saveError:
    ld hl,msgSave
    jr showText
uploadError:
    ld hl,msgUpload
    jr showText
missingM4:
    ld hl,msgM4
    jr showText
usage:
    ld hl,msgUsage
showText:
    ld a,(hl)
    or a
    jr z,done
    inc hl
    push hl
    call #bb5a
    pop hl
    jr showText
done:
    scf
    ret

    include "picker.asm"

banner: db "M4 Run v1.0 - |M4RUN",13,10,0
msgSpace: db "M4RUN: Not enough free BASIC RAM",13,10,0
msgUsage: db "Use |M4RUN or |M4RUN,",34,"Game.cpr",34,13,10,0
msgCart: db "M4RUN: Cannot read CPR",13,10,0
msgSave: db "M4RUN: Check SAV access, size and ID",13,10,0
msgCreate: db "M4RUN: Cannot create /saves file",13,10,0
msgUpload: db "M4RUN: Upload failed",13,10,0
msgM4: db "M4RUN: M4 CTRUP command missing",13,10,0
msgBoot: db "M4RUN: No cartridge reset",13,10,0
prefix: db "/saves/"
extension: db ".CPR",0
suffix: db "SAV",0
uploadName: db "CTRU","P"+128
riff: db "RIFF"
firstBank: db "AMS!cb00",0,#40,0,0
magic: db "M4SAVE",1
trailer: db "M4OK"
boardOK: db "Successfully flashed."
boardEnd:
emuOK: db "Cartridge uploaded."
emuEnd:
makeDir: db 9,#10,#43,"/saves",0
listPacket: db 3,6,#43,120
; sendHandle supplies the descriptor on the wire.
markerSeek: db 7,5,#43,4,#40,0,0
closePacket: db 3,4,#43
sizePacket: db 3,#11,#43
blankPacket: db 131,3,#43
    ds 128,0
    assert $ <= #10000
    ds #10000-$,0

