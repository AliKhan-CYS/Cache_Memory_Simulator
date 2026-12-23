
TITLE Memory Access and Cache Performance Analyzer (main.asm)

INCLUDE Irvine32.inc

MAX_LINES EQU 16
MAX_TRACE EQU 100

.data
; --- Shared Data (do not rename or duplicate) ---
cacheValid  BYTE  MAX_LINES DUP(0)
cacheTags   DWORD MAX_LINES DUP(0)
cacheBlocks DWORD MAX_LINES DUP(0)
trace       DWORD MAX_TRACE DUP(0)
traceCount  DWORD 0
lineCount   DWORD 4
indexBits   DWORD 2
hitCount    DWORD 0
missCount   DWORD 0
accessCount DWORD 0
curBlock    DWORD 0
curIndex    DWORD 0
curTag      DWORD 0
curOffset   DWORD 0
curHit      BYTE  0

; --- Person 1 Data ---
msgSelectSize  BYTE "Select cache size (4, 8, or 16 lines): ", 0
msgBadSize     BYTE "Invalid cache size. Please enter 4, 8, or 16.", 0
msgSizeUpdated BYTE "Cache size set to ", 0
msgLinesSuffix BYTE " lines.", 0

; --- Person 2 Data ---
seqTrace       DWORD 0, 1, 2, 3, 4, 5, 6, 7
SEQ_TRACE_LEN  EQU   LENGTHOF seqTrace
confTrace      DWORD 0, 16, 0, 16
CONF_TRACE_LEN EQU   LENGTHOF confTrace

; --- Person 3 Data ---
msgSkeleton BYTE "Cache Simulator skeleton ready.", 0

.code
; ==========================================================
; Person 1 Procedures: Cache Logic
; ==========================================================

SelectCacheSize PROC USES eax edx
scs_prompt:
    mov  edx, OFFSET msgSelectSize
    call WriteString
    call ReadDec
    jc   scs_invalid

    cmp  eax, 4
    je   scs_set_4
    cmp  eax, 8
    je   scs_set_8
    cmp  eax, 16
    je   scs_set_16
    jmp  scs_invalid

scs_set_4:
    mov  lineCount, 4
    mov  indexBits, 2
    jmp  scs_done

scs_set_8:
    mov  lineCount, 8
    mov  indexBits, 3
    jmp  scs_done

scs_set_16:
    mov  lineCount, 16
    mov  indexBits, 4
    jmp  scs_done

scs_invalid:
    mov  edx, OFFSET msgBadSize
    call WriteString
    call Crlf
    jmp  scs_prompt

scs_done:
    mov  edx, OFFSET msgSizeUpdated
    call WriteString
    mov  eax, lineCount
    call WriteDec
    mov  edx, OFFSET msgLinesSuffix
    call WriteString
    call Crlf
    ret
SelectCacheSize ENDP

InitializeCache PROC USES eax ecx
    mov  ecx, MAX_LINES            ; clear all 16 slots so no stale state remains
    mov  eax, 0
ic_loop:
    mov  cacheValid[eax], 0
    mov  cacheTags[eax*4], 0
    mov  cacheBlocks[eax*4], 0
    inc  eax
    loop ic_loop

    mov  hitCount, 0
    mov  missCount, 0
    mov  accessCount, 0
    mov  curBlock, 0
    mov  curIndex, 0
    mov  curTag, 0
    mov  curOffset, 0
    mov  curHit, 0
    ret
InitializeCache ENDP

ProcessAddress PROC
    ret
ProcessAddress ENDP

; ==========================================================
; Person 2 Procedures: Traces and Files
; ==========================================================

LoadBuiltInTrace PROC USES eax ecx esi edi
    cmp  eax, 1
    je   lbt_seq
    cmp  eax, 2
    je   lbt_conf
    mov  traceCount, 0
    jmp  lbt_done

lbt_seq:
    mov  esi, OFFSET seqTrace
    mov  ecx, SEQ_TRACE_LEN
    jmp  lbt_copy

lbt_conf:
    mov  esi, OFFSET confTrace
    mov  ecx, CONF_TRACE_LEN

lbt_copy:
    mov  traceCount, ecx
    mov  edi, OFFSET trace
lbt_loop:
    mov  eax, [esi]
    mov  [edi], eax
    add  esi, TYPE DWORD
    add  edi, TYPE DWORD
    loop lbt_loop

lbt_done:
    ret
LoadBuiltInTrace ENDP

LoadTraceFile PROC
    ret
LoadTraceFile ENDP

ParseTrace PROC
    ret
ParseTrace ENDP

RunTrace PROC
    ret
RunTrace ENDP

; ==========================================================
; Person 3 Procedures: Menu and Output
; ==========================================================

DisplayMenu PROC
    ret
DisplayMenu ENDP

DisplayAccessResult PROC
    ret
DisplayAccessResult ENDP

DisplayCacheTable PROC
    ret
DisplayCacheTable ENDP

DisplayStatistics PROC
    ret
DisplayStatistics ENDP

main PROC
    call SelectCacheSize

    mov  eax, lineCount
    call WriteDec
    call Crlf
    mov  eax, indexBits
    call WriteDec
    call Crlf
    exit
main ENDP

END main