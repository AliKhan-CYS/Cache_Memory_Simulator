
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
FILE_NAME_SIZE EQU 260
FILE_BUF_SIZE  EQU 4096

fileName       BYTE  FILE_NAME_SIZE DUP(0)
fileBuf        BYTE  FILE_BUF_SIZE DUP(0)
fileHandle     DWORD 0
bytesRead      DWORD 0

msgEnterFile   BYTE "Enter trace file path: ", 0
msgEmptyName   BYTE "Error: File name cannot be empty.", 0
msgOpenError   BYTE "Error: Could not open file.", 0
msgReadError   BYTE "Error: Could not read file.", 0
msgEmptyFile   BYTE "Error: Trace file is empty or contains no addresses.", 0
msgBadChar     BYTE "Error: Invalid character found in trace file.", 0
msgOverflow    BYTE "Error: Address exceeds 32-bit unsigned range (4294967295).", 0
msgTooMany     BYTE "Error: Trace file exceeds maximum of 100 addresses.", 0
msgLoadedPre   BYTE "Loaded ", 0
msgLoadedPost  BYTE " address(es) from file.", 0
msgSimStart    BYTE "--- Starting Cache Simulation ---", 0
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

InitializeCache PROC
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

LoadTraceFile PROC USES eax ecx edx
    mov  traceCount, 0

    mov  edx, OFFSET msgEnterFile
    call WriteString
    mov  edx, OFFSET fileName
    mov  ecx, SIZEOF fileName
    call ReadString
    cmp  eax, 0
    je   ltf_empty_name

    mov  edx, OFFSET fileName
    call OpenInputFile
    mov  fileHandle, eax
    cmp  eax, INVALID_HANDLE_VALUE
    je   ltf_open_err

    mov  eax, fileHandle
    mov  edx, OFFSET fileBuf
    mov  ecx, FILE_BUF_SIZE
    call ReadFromFile
    mov  bytesRead, eax
    mov  eax, fileHandle
    call CloseFile
    jc   ltf_read_err

    cmp  bytesRead, 0
    je   ltf_empty_file

    call ParseTrace                ; CF=0 on success, CF=1 on error
    jc   ltf_done

    mov  edx, OFFSET msgLoadedPre
    call WriteString
    mov  eax, traceCount
    call WriteDec
    mov  edx, OFFSET msgLoadedPost
    call WriteString
    call Crlf
    clc
    jmp  ltf_done

ltf_empty_name:
    mov  edx, OFFSET msgEmptyName
    call WriteString
    call Crlf
    stc
    jmp  ltf_done

ltf_open_err:
    mov  edx, OFFSET msgOpenError
    call WriteString
    call Crlf
    stc
    jmp  ltf_done

ltf_read_err:
    mov  edx, OFFSET msgReadError
    call WriteString
    call Crlf
    stc
    jmp  ltf_done

ltf_empty_file:
    mov  edx, OFFSET msgEmptyFile
    call WriteString
    call Crlf
    stc

ltf_done:
    ret
LoadTraceFile ENDP

ParseTrace PROC USES eax ebx ecx edx esi edi
    mov  traceCount, 0
    mov  ecx, bytesRead
    cmp  ecx, 0
    je   pt_empty

    mov  esi, OFFSET fileBuf
    mov  edi, OFFSET trace

pt_skip_ws:
    cmp  ecx, 0
    je   pt_finish
    movzx ebx, BYTE PTR [esi]
    cmp  bl, ' '
    je   pt_ws_next
    cmp  bl, 9                     ; tab
    je   pt_ws_next
    cmp  bl, 13                    ; CR
    je   pt_ws_next
    cmp  bl, 10                    ; LF
    je   pt_ws_next
    jmp  pt_start_num

pt_ws_next:
    inc  esi
    dec  ecx
    jmp  pt_skip_ws

pt_start_num:
    cmp  bl, '0'
    jb   pt_bad_char
    cmp  bl, '9'
    ja   pt_bad_char
    mov  eax, 0

pt_digit_loop:
    cmp  ecx, 0
    je   pt_store_num              ; EOF without trailing newline is valid
    movzx ebx, BYTE PTR [esi]
    cmp  bl, '0'
    jb   pt_after_digits
    cmp  bl, '9'
    ja   pt_after_digits

    sub  ebx, '0'                  ; digit (0..9)
    cmp  eax, 429496729            ; max uint32 = 429496729 * 10 + 5
    ja   pt_overflow
    jb   pt_safe_mul
    cmp  ebx, 5
    ja   pt_overflow
pt_safe_mul:
    mov  edx, 10
    mul  edx
    add  eax, ebx

    inc  esi
    dec  ecx
    jmp  pt_digit_loop

pt_after_digits:
    cmp  ecx, 0
    je   pt_store_num
    movzx ebx, BYTE PTR [esi]
    cmp  bl, ' '
    je   pt_trail_next
    cmp  bl, 9                     ; tab
    je   pt_trail_next
    cmp  bl, 13                    ; CR
    je   pt_store_num
    cmp  bl, 10                    ; LF
    je   pt_store_num
    jmp  pt_bad_char

pt_trail_next:
    inc  esi
    dec  ecx
    jmp  pt_after_digits

pt_store_num:
    cmp  traceCount, MAX_TRACE
    jae  pt_too_many
    mov  [edi], eax
    add  edi, TYPE DWORD
    inc  traceCount
    jmp  pt_skip_ws

pt_finish:
    cmp  traceCount, 0
    je   pt_empty
    clc
    ret

pt_empty:
    mov  traceCount, 0
    mov  edx, OFFSET msgEmptyFile
    call WriteString
    call Crlf
    stc
    ret

pt_bad_char:
    mov  traceCount, 0
    mov  edx, OFFSET msgBadChar
    call WriteString
    call Crlf
    stc
    ret

pt_overflow:
    mov  traceCount, 0
    mov  edx, OFFSET msgOverflow
    call WriteString
    call Crlf
    stc
    ret

pt_too_many:
    mov  traceCount, 0
    mov  edx, OFFSET msgTooMany
    call WriteString
    call Crlf
    stc
    ret
ParseTrace ENDP

RunTrace PROC USES eax ecx edx esi
    call InitializeCache
    mov  ecx, traceCount
    cmp  ecx, 0
    je   rt_done

    mov  edx, OFFSET msgSimStart
    call WriteString
    call Crlf

    mov  esi, OFFSET trace
rt_loop:
    mov  eax, [esi]
    call ProcessAddress            ; preserves EAX for DisplayAccessResult
    call DisplayAccessResult
    call DisplayCacheTable
    add  esi, TYPE DWORD
    loop rt_loop

rt_done:
    call DisplayStatistics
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
    mov  edx, OFFSET msgSkeleton
    call WriteString
    call Crlf
    exit
main ENDP

END main