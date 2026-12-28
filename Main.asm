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
msgSelectSize   BYTE "Select cache size (4, 8, or 16 lines): ", 0
msgBadSize      BYTE "Invalid cache size. Please enter 4, 8, or 16.", 0
msgSizeUpdated  BYTE "Cache size set to ", 0
msgLinesSuffix  BYTE " lines.", 0
scsBuf          BYTE 64 DUP(0)

; --- Person 2 Data ---
seqTrace        DWORD 0, 1, 2, 3, 4, 5, 6, 7
SEQ_TRACE_LEN   EQU   LENGTHOF seqTrace
confTrace       DWORD 0, 16, 0, 16
CONF_TRACE_LEN  EQU   LENGTHOF confTrace

FILE_NAME_SIZE  EQU 260
FILE_BUF_SIZE   EQU 4096

fileName        BYTE  FILE_NAME_SIZE DUP(0)
fileBuf         BYTE  (FILE_BUF_SIZE + 1) DUP(0)
fileHandle      DWORD 0
bytesRead       DWORD 0

msgEnterFile    BYTE "Enter trace file path: ", 0
msgEmptyName    BYTE "Error: File name cannot be empty.", 0
msgOpenError    BYTE "Error: Could not open file.", 0
msgReadError    BYTE "Error: Could not read file.", 0
msgEmptyFile    BYTE "Error: Trace file is empty or contains no addresses.", 0
msgBadChar      BYTE "Error: Invalid character found in trace file.", 0
msgOverflow     BYTE "Error: Address exceeds 32-bit unsigned range (4294967295).", 0
msgTooMany      BYTE "Error: Trace file exceeds maximum of 100 addresses.", 0
msgLoadedPre    BYTE "Loaded ", 0
msgLoadedPost   BYTE " address(es) from file.", 0
msgSimStart     BYTE "--- Starting Cache Simulation ---", 0
msgFileTooLarge BYTE "Error: Trace file exceeds 4096-byte buffer limit.", 0
msgEmptyTrace   BYTE "No addresses loaded to simulate.", 0
quietMode       BYTE 0             ; 0 = step-by-step demo, 1 = summary only

; --- Person 3 Data ---
msgTitleLine    BYTE "==============================================", 0
msgTitle        BYTE "  Memory Access and Cache Performance Analyzer", 0
msgCurSize      BYTE "  Current Cache Size: ", 0
msgCurSizeEnd   BYTE " lines (4-byte blocks)", 0
msgMenuLine     BYTE "----------------------------------------------", 0
msgOpt1         BYTE "  1. Run Sequential Built-in Trace (0..7)", 0
msgOpt2         BYTE "  2. Run Conflict Built-in Trace (0, lines*4)", 0
msgOpt3         BYTE "  3. Load and Run External Trace File", 0
msgOpt4         BYTE "  4. Change Cache Size (4, 8, or 16 lines)", 0
msgOpt5         BYTE "  5. View Instructions", 0
msgOpt6         BYTE "  6. Run Test Files (tests\ folder)", 0
msgOpt7         BYTE "  7. Exit", 0
msgChoice       BYTE "  Enter choice (1-7): ", 0
msgBadChoice    BYTE "Invalid choice. Please enter a number from 1 to 7.", 0
msgGoodbye      BYTE "Exiting Cache Performance Analyzer. Goodbye!", 0
msgInstr        BYTE "Instructions:", 0Dh, 0Ah
                BYTE "1. Direct-mapped cache with fixed 4-byte blocks.", 0Dh, 0Ah
                BYTE "2. Choose 4, 8, or 16 cache lines (option 4).", 0Dh, 0Ah
                BYTE "3. Built-in traces test sequential hits and conflict misses.", 0Dh, 0Ah
                BYTE "4. External files: one unsigned 32-bit decimal address per line", 0Dh, 0Ah
                BYTE "   (0 to 4294967295, max 100 addresses, blank lines allowed).", 0Dh, 0Ah
                BYTE "5. Option 6 runs verified test files in tests\ and explains each.", 0Dh, 0Ah
                BYTE "6. Address breakdown: offset=addr&3, block=addr>>2,", 0Dh, 0Ah
                BYTE "   index=block&(lines-1), tag=block>>indexBits.", 0

msgResAddr      BYTE "Addr=", 0
msgResBlock     BYTE " | Block=", 0
msgResIndex     BYTE " | Index=", 0
msgResTag       BYTE " | Tag=", 0
msgResOffset    BYTE " | Offset=", 0
msgResSep       BYTE " => ", 0
msgHit          BYTE "HIT", 0
msgMiss         BYTE "MISS", 0
msgTblHeader    BYTE "Line", 9, "Valid", 9, "Tag", 9, "Block", 0
msgTblRule      BYTE "----", 9, "-----", 9, "---", 9, "-----", 0
msgTab          BYTE 9, 0
msgDash         BYTE "-", 0

msgStatsHdr     BYTE "======== Cache Statistics ========", 0
msgStatAccess   BYTE "Total Accesses : ", 0
msgStatHits     BYTE "Cache Hits     : ", 0
msgStatMisses   BYTE "Cache Misses   : ", 0
msgStatRatio    BYTE "Hit Ratio      : ", 0
msgPercent      BYTE "%", 0
msgStatsRule    BYTE "==================================", 0
menuBuf         BYTE 64 DUP(0)

; --- Test Files Suite Strings (Option 6) ---
msgTfTitle      BYTE "  Test Files Suite (tests\ folder)", 0
msgTfMenu1      BYTE "  1. sequential.txt       - Spatial locality (0..7)", 0
msgTfMenu2      BYTE "  2. conflict.txt         - Static conflict trace (0,16,0,16)", 0
msgTfMenu3      BYTE "  3. boundary_u32.txt     - Max uint32 (4294967295) & block hit", 0
msgTfMenu4      BYTE "  4. no_final_newline.txt - EOF without trailing CR/LF (0,4,0)", 0
msgTfMenu5      BYTE "  5. empty.txt            - 0-byte empty file rejection", 0
msgTfMenu6      BYTE "  6. invalid_letters.txt  - Non-digit char '12a' rejection", 0
msgTfMenu7      BYTE "  7. overflow_u32.txt     - 4294967296 overflow rejection", 0
msgTfMenu8      BYTE "  8. too_many_101.txt     - 101 addresses (>100) rejection", 0
msgTfMenu9      BYTE "  9. Run ALL 8 Test Files (compact summary)", 0
msgTfMenu0      BYTE "  0. Back to Main Menu", 0
msgTfChoice     BYTE "  Enter test choice (0-9): ", 0
msgTfBad        BYTE "Invalid choice. Please enter a number from 0 to 9.", 0
msgTfRunHdr     BYTE "=== Test File: ", 0
msgTfRunEnd     BYTE " ===", 0
msgTfWhat       BYTE "Tests    : ", 0
msgTfExpect     BYTE "Expected : ", 0
msgTfAllDone    BYTE "Finished running all 8 test files.", 0

tfPath1 BYTE "tests\sequential.txt", 0
tfPath2 BYTE "tests\conflict.txt", 0
tfPath3 BYTE "tests\boundary_u32.txt", 0
tfPath4 BYTE "tests\no_final_newline.txt", 0
tfPath5 BYTE "tests\empty.txt", 0
tfPath6 BYTE "tests\invalid_letters.txt", 0
tfPath7 BYTE "tests\overflow_u32.txt", 0
tfPath8 BYTE "tests\too_many_101.txt", 0

tfDesc1 BYTE "Spatial locality across two 4-byte blocks (0..7).", 0
tfDesc2 BYTE "Static 0,16,0,16 trace (conflicts at 4L, fits at 8/16L).", 0
tfDesc3 BYTE "Unsigned 32-bit max (4294967295) & same-block hit.", 0
tfDesc4 BYTE "Valid addresses with no final newline at EOF (0,4,0).", 0
tfDesc5 BYTE "0-byte file must be rejected cleanly with no crash.", 0
tfDesc6 BYTE "Mixed non-digit token '12a' must be rejected.", 0
tfDesc7 BYTE "Value 4294967296 (2^32) exceeds uint32 range.", 0
tfDesc8 BYTE "101 addresses (0..100) exceeds MAX_TRACE (100).", 0

tfExp1  BYTE "8 acc, 6 hits, 2 misses (75%) at 4/8/16 lines.", 0
tfExp2  BYTE "4L: 0 hits/4 misses (0%) | 8L/16L: 2 hits/2 misses (50%).", 0
tfExp3  BYTE "4L: 2H/2M (50%); max->B=1073741823,I=3,T=268435455,O=3.", 0
tfExp4  BYTE "3 acc, 1 hit, 2 misses (33%, integer truncated).", 0
tfExp5  BYTE "Error: Trace file is empty or contains no addresses.", 0
tfExp6  BYTE "Error: Invalid character found in trace file.", 0
tfExp7  BYTE "Error: Address exceeds 32-bit unsigned range (4294967295).", 0
tfExp8  BYTE "Error: Trace file exceeds maximum of 100 addresses.", 0

tfPaths DWORD OFFSET tfPath1, OFFSET tfPath2, OFFSET tfPath3, OFFSET tfPath4
        DWORD OFFSET tfPath5, OFFSET tfPath6, OFFSET tfPath7, OFFSET tfPath8
tfDescs DWORD OFFSET tfDesc1, OFFSET tfDesc2, OFFSET tfDesc3, OFFSET tfDesc4
        DWORD OFFSET tfDesc5, OFFSET tfDesc6, OFFSET tfDesc7, OFFSET tfDesc8
tfExps  DWORD OFFSET tfExp1,  OFFSET tfExp2,  OFFSET tfExp3,  OFFSET tfExp4
        DWORD OFFSET tfExp5,  OFFSET tfExp6,  OFFSET tfExp7,  OFFSET tfExp8

.code
; ==========================================================
; Person 1 Procedures: Cache Logic
; ==========================================================

SelectCacheSize PROC USES eax ebx ecx edx esi
scs_prompt:
    mov  edx, OFFSET msgSelectSize
    call WriteString
    mov  edx, OFFSET scsBuf
    mov  ecx, SIZEOF scsBuf
    call ReadString
    cmp  eax, 0
    je   scs_invalid

    mov  esi, OFFSET scsBuf
    mov  ecx, eax
scs_skip_lead:
    cmp  ecx, 0
    je   scs_invalid
    mov  bl, [esi]
    cmp  bl, ' '
    je   scs_lead_ws
    cmp  bl, 9                     ; tab
    jne  scs_parse_start
scs_lead_ws:
    inc  esi
    dec  ecx
    jmp  scs_skip_lead

scs_parse_start:
    mov  eax, 0
    mov  bl, [esi]
    cmp  bl, '0'
    jb   scs_invalid
    cmp  bl, '9'
    ja   scs_invalid

scs_digit_loop:
    cmp  ecx, 0
    je   scs_check_val
    movzx ebx, BYTE PTR [esi]
    cmp  bl, '0'
    jb   scs_skip_trail
    cmp  bl, '9'
    ja   scs_skip_trail
    sub  ebx, '0'
    cmp  eax, 429496729
    ja   scs_invalid
    jb   scs_safe_mul
    cmp  ebx, 5
    ja   scs_invalid
scs_safe_mul:
    mov  edx, 10
    mul  edx
    add  eax, ebx
    inc  esi
    dec  ecx
    jmp  scs_digit_loop

scs_skip_trail:
    cmp  ecx, 0
    je   scs_check_val
    mov  bl, [esi]
    cmp  bl, ' '
    je   scs_trail_ws
    cmp  bl, 9
    jne  scs_invalid               ; reject trailing non-whitespace
scs_trail_ws:
    inc  esi
    dec  ecx
    jmp  scs_skip_trail

scs_check_val:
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
    call InitializeCache           ; clear stale metadata after resize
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

ProcessAddress PROC USES eax ebx ecx edx
    ; 1. Byte offset = address AND 3 (4-byte block size)
    mov  ebx, eax
    and  ebx, 3
    mov  curOffset, ebx

    ; 2. Block number = address SHR 2 (unsigned logical shift)
    shr  eax, 2
    mov  curBlock, eax

    ; 3. Cache index = block AND (lineCount - 1)
    mov  ebx, lineCount
    dec  ebx                       ; mask: 3 (4 lines), 7 (8 lines), 15 (16 lines)
    mov  edx, eax
    and  edx, ebx
    mov  curIndex, edx             ; EDX = curIndex

    ; 4. Tag = block SHR indexBits (unsigned logical shift)
    mov  ecx, indexBits
    shr  eax, cl
    mov  curTag, eax               ; EAX = curTag

    ; 5. Count this memory access
    inc  accessCount

    ; 6. Check valid bit and compare stored tag at line curIndex
    cmp  cacheValid[edx], 1
    jne  pa_miss
    cmp  cacheTags[edx*4], eax
    jne  pa_miss

    ; HIT
    mov  curHit, 1
    inc  hitCount
    jmp  pa_done

pa_miss:
    ; MISS: load new block or replace existing block metadata
    mov  curHit, 0
    inc  missCount
    mov  cacheValid[edx], 1
    mov  cacheTags[edx*4], eax
    mov  ebx, curBlock
    mov  cacheBlocks[edx*4], ebx

pa_done:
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
    mov  eax, lineCount
    shl  eax, 2                    ; lines * 4 bytes maps to the same index as 0
    mov  confTrace[4], eax
    mov  confTrace[12], eax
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

LoadFileFromPath PROC USES eax ecx edx
    mov  traceCount, 0

    call OpenInputFile
    mov  fileHandle, eax
    cmp  eax, INVALID_HANDLE_VALUE
    je   lfp_open_err

    mov  eax, fileHandle
    mov  edx, OFFSET fileBuf
    mov  ecx, FILE_BUF_SIZE + 1    ; +1 byte detects silent truncation
    call ReadFromFile
    pushfd                         ; preserve CF from ReadFromFile
    mov  bytesRead, eax
    mov  eax, fileHandle
    call CloseFile                 ; always close open handle
    popfd
    jc   lfp_read_err

    cmp  bytesRead, FILE_BUF_SIZE
    ja   lfp_too_large

    cmp  bytesRead, 0
    je   lfp_empty_file

    call ParseTrace                ; CF=0 on success, CF=1 on error
    jc   lfp_done

    mov  edx, OFFSET msgLoadedPre
    call WriteString
    mov  eax, traceCount
    call WriteDec
    mov  edx, OFFSET msgLoadedPost
    call WriteString
    call Crlf
    clc
    jmp  lfp_done

lfp_open_err:
    mov  edx, OFFSET msgOpenError
    call WriteString
    call Crlf
    stc
    jmp  lfp_done

lfp_read_err:
    mov  edx, OFFSET msgReadError
    call WriteString
    call Crlf
    stc
    jmp  lfp_done

lfp_too_large:
    mov  edx, OFFSET msgFileTooLarge
    call WriteString
    call Crlf
    stc
    jmp  lfp_done

lfp_empty_file:
    mov  edx, OFFSET msgEmptyFile
    call WriteString
    call Crlf
    stc

lfp_done:
    ret
LoadFileFromPath ENDP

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
    cmp  fileName, '"'
    jne  ltf_open
    cmp  fileName[eax-1], '"'
    jne  ltf_open
    mov  fileName[eax-1], 0
    inc  edx
ltf_open:
    call LoadFileFromPath          ; returns CF=0 on success, CF=1 on error
    ret

ltf_empty_name:
    mov  edx, OFFSET msgEmptyName
    call WriteString
    call Crlf
    stc
    ret
LoadTraceFile ENDP

ParseTrace PROC USES eax ebx ecx edx esi edi
    mov  traceCount, 0
    mov  ecx, bytesRead
    cmp  ecx, 0
    je   pt_empty

    mov  esi, OFFSET fileBuf
    mov  edi, OFFSET trace

    cmp  ecx, 3
    jb   pt_skip_ws
    cmp  fileBuf[0], 0EFh
    jne  pt_skip_ws
    cmp  fileBuf[1], 0BBh
    jne  pt_skip_ws
    cmp  fileBuf[2], 0BFh
    jne  pt_skip_ws
    add  esi, 3
    sub  ecx, 3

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
    jne  rt_start
    mov  edx, OFFSET msgEmptyTrace
    call WriteString
    call Crlf
    call DisplayStatistics
    ret

rt_start:
    cmp  quietMode, 1
    je   rt_no_hdr
    mov  edx, OFFSET msgSimStart
    call WriteString
    call Crlf
rt_no_hdr:

    mov  esi, OFFSET trace
rt_loop:
    mov  eax, [esi]
    call ProcessAddress            ; preserves EAX for DisplayAccessResult
    cmp  quietMode, 1
    je   rt_next
    call DisplayAccessResult
    call DisplayCacheTable
    call WaitMsg                   ; pause so each hit/miss can be explained
    call Crlf
rt_next:
    add  esi, TYPE DWORD
    loop rt_loop

    call DisplayStatistics
    ret
RunTrace ENDP

; ==========================================================
; Person 3 Procedures: Menu and Output
; ==========================================================

DisplayMenu PROC USES eax edx
    call Clrscr
    mov  edx, OFFSET msgTitleLine
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTitle
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTitleLine
    call WriteString
    call Crlf

    mov  edx, OFFSET msgCurSize
    call WriteString
    mov  eax, lineCount
    call WriteDec
    mov  edx, OFFSET msgCurSizeEnd
    call WriteString
    call Crlf

    mov  edx, OFFSET msgMenuLine
    call WriteString
    call Crlf
    mov  edx, OFFSET msgOpt1
    call WriteString
    call Crlf
    mov  edx, OFFSET msgOpt2
    call WriteString
    call Crlf
    mov  edx, OFFSET msgOpt3
    call WriteString
    call Crlf
    mov  edx, OFFSET msgOpt4
    call WriteString
    call Crlf
    mov  edx, OFFSET msgOpt5
    call WriteString
    call Crlf
    mov  edx, OFFSET msgOpt6
    call WriteString
    call Crlf
    mov  edx, OFFSET msgOpt7
    call WriteString
    call Crlf
    mov  edx, OFFSET msgMenuLine
    call WriteString
    call Crlf
    mov  edx, OFFSET msgChoice
    call WriteString
    ret
DisplayMenu ENDP

DisplayAccessResult PROC USES eax edx
    push eax                       ; save address before WriteString
    mov  edx, OFFSET msgResAddr
    call WriteString
    pop  eax
    call WriteDec

    mov  edx, OFFSET msgResBlock
    call WriteString
    mov  eax, curBlock
    call WriteDec

    mov  edx, OFFSET msgResIndex
    call WriteString
    mov  eax, curIndex
    call WriteDec

    mov  edx, OFFSET msgResTag
    call WriteString
    mov  eax, curTag
    call WriteDec

    mov  edx, OFFSET msgResOffset
    call WriteString
    mov  eax, curOffset
    call WriteDec

    mov  edx, OFFSET msgResSep
    call WriteString
    cmp  curHit, 1
    je   dar_hit
    mov  edx, OFFSET msgMiss
    jmp  dar_print_status
dar_hit:
    mov  edx, OFFSET msgHit
dar_print_status:
    call WriteString
    call Crlf
    ret
DisplayAccessResult ENDP

DisplayCacheTable PROC USES eax ecx edx esi
    mov  edx, OFFSET msgTblHeader
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTblRule
    call WriteString
    call Crlf

    mov  ecx, lineCount
    mov  esi, 0
dct_loop:
    mov  eax, esi
    call WriteDec
    mov  edx, OFFSET msgTab
    call WriteString

    movzx eax, cacheValid[esi]
    call WriteDec
    mov  edx, OFFSET msgTab
    call WriteString

    cmp  cacheValid[esi], 0
    je   dct_empty

    mov  eax, cacheTags[esi*4]
    call WriteDec
    mov  edx, OFFSET msgTab
    call WriteString

    mov  eax, cacheBlocks[esi*4]
    call WriteDec
    jmp  dct_next

dct_empty:
    mov  edx, OFFSET msgDash
    call WriteString
    mov  edx, OFFSET msgTab
    call WriteString
    mov  edx, OFFSET msgDash
    call WriteString

dct_next:
    call Crlf
    inc  esi
    loop dct_loop

    call Crlf
    ret
DisplayCacheTable ENDP

DisplayStatistics PROC USES eax ebx edx
    mov  edx, OFFSET msgStatsHdr
    call WriteString
    call Crlf

    mov  edx, OFFSET msgStatAccess
    call WriteString
    mov  eax, accessCount
    call WriteDec
    call Crlf

    mov  edx, OFFSET msgStatHits
    call WriteString
    mov  eax, hitCount
    call WriteDec
    call Crlf

    mov  edx, OFFSET msgStatMisses
    call WriteString
    mov  eax, missCount
    call WriteDec
    call Crlf

    mov  edx, OFFSET msgStatRatio
    call WriteString
    cmp  accessCount, 0
    je   ds_zero

    mov  eax, hitCount
    mov  ebx, 100
    mul  ebx                       ; EDX:EAX = hitCount * 100
    div  accessCount               ; EAX = integer percentage
    jmp  ds_print_ratio

ds_zero:
    mov  eax, 0

ds_print_ratio:
    call WriteDec
    mov  edx, OFFSET msgPercent
    call WriteString
    call Crlf
    mov  edx, OFFSET msgStatsRule
    call WriteString
    call Crlf
    ret
DisplayStatistics ENDP

RunSingleTest PROC USES eax ebx edx
    ; Input: EAX = test number (1..8)
    dec  eax
    mov  ebx, eax

    mov  edx, OFFSET msgTfRunHdr
    call WriteString
    mov  edx, tfPaths[ebx*4]
    call WriteString
    mov  edx, OFFSET msgTfRunEnd
    call WriteString
    call Crlf

    mov  edx, OFFSET msgTfWhat
    call WriteString
    mov  edx, tfDescs[ebx*4]
    call WriteString
    call Crlf

    mov  edx, OFFSET msgTfExpect
    call WriteString
    mov  edx, tfExps[ebx*4]
    call WriteString
    call Crlf

    mov  edx, tfPaths[ebx*4]
    call LoadFileFromPath          ; prints Loaded/Error; sets CF
    jc   rst_done
    call RunTrace

rst_done:
    call Crlf
    ret
RunSingleTest ENDP

RunTestSuite PROC USES eax ebx ecx edx esi
rts_loop:
    call Clrscr
    mov  edx, OFFSET msgTitleLine
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTfTitle
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTitleLine
    call WriteString
    call Crlf

    mov  edx, OFFSET msgCurSize
    call WriteString
    mov  eax, lineCount
    call WriteDec
    mov  edx, OFFSET msgCurSizeEnd
    call WriteString
    call Crlf

    mov  edx, OFFSET msgMenuLine
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTfMenu1
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTfMenu2
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTfMenu3
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTfMenu4
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTfMenu5
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTfMenu6
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTfMenu7
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTfMenu8
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTfMenu9
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTfMenu0
    call WriteString
    call Crlf
    mov  edx, OFFSET msgMenuLine
    call WriteString
    call Crlf
    mov  edx, OFFSET msgTfChoice
    call WriteString

    mov  edx, OFFSET menuBuf
    mov  ecx, SIZEOF menuBuf
    call ReadString
    cmp  eax, 0
    je   rts_invalid

    mov  esi, OFFSET menuBuf
    mov  ecx, eax
rts_skip_lead:
    cmp  ecx, 0
    je   rts_invalid
    mov  bl, [esi]
    cmp  bl, ' '
    je   rts_lead_next
    cmp  bl, 9                     ; tab
    jne  rts_got_char
rts_lead_next:
    inc  esi
    dec  ecx
    jmp  rts_skip_lead

rts_got_char:
    mov  al, [esi]
    cmp  al, '0'
    jb   rts_invalid
    cmp  al, '9'
    ja   rts_invalid
    inc  esi
    dec  ecx

rts_skip_trail:
    cmp  ecx, 0
    je   rts_dispatch
    mov  bl, [esi]
    cmp  bl, ' '
    je   rts_trail_next
    cmp  bl, 9
    jne  rts_invalid               ; reject trailing chars like "1abc" or "12"
rts_trail_next:
    inc  esi
    dec  ecx
    jmp  rts_skip_trail

rts_dispatch:
    sub  al, '0'
    movzx eax, al
    cmp  eax, 0
    je   rts_exit
    cmp  eax, 9
    je   rts_run_all

    mov  quietMode, 0
    call Crlf
    call RunSingleTest
    call WaitMsg
    jmp  rts_loop

rts_run_all:
    mov  quietMode, 1
    call Crlf
    mov  eax, 1
    mov  ecx, 8
rts_all_loop:
    call RunSingleTest
    inc  eax
    loop rts_all_loop
    mov  quietMode, 0
    mov  edx, OFFSET msgTfAllDone
    call WriteString
    call Crlf
    call WaitMsg
    jmp  rts_loop

rts_invalid:
    mov  edx, OFFSET msgTfBad
    call WriteString
    call Crlf
    call WaitMsg
    jmp  rts_loop

rts_exit:
    mov  quietMode, 0
    ret
RunTestSuite ENDP

main PROC
main_loop:
    call DisplayMenu
    mov  edx, OFFSET menuBuf
    mov  ecx, SIZEOF menuBuf
    call ReadString
    cmp  eax, 0
    je   main_invalid

    mov  esi, OFFSET menuBuf
    mov  ecx, eax
main_skip_lead:
    cmp  ecx, 0
    je   main_invalid
    mov  bl, [esi]
    cmp  bl, ' '
    je   main_lead_next
    cmp  bl, 9                     ; tab
    jne  main_got_char
main_lead_next:
    inc  esi
    dec  ecx
    jmp  main_skip_lead

main_got_char:
    mov  al, [esi]
    cmp  al, '1'
    jb   main_invalid
    cmp  al, '7'
    ja   main_invalid
    inc  esi
    dec  ecx

main_skip_trail:
    cmp  ecx, 0
    je   main_dispatch
    mov  bl, [esi]
    cmp  bl, ' '
    je   main_trail_next
    cmp  bl, 9
    jne  main_invalid              ; reject trailing chars like "1abc" or "12"
main_trail_next:
    inc  esi
    dec  ecx
    jmp  main_skip_trail

main_dispatch:
    sub  al, '0'
    movzx eax, al

    cmp  eax, 1
    je   main_opt1
    cmp  eax, 2
    je   main_opt2
    cmp  eax, 3
    je   main_opt3
    cmp  eax, 4
    je   main_opt4
    cmp  eax, 5
    je   main_opt5
    cmp  eax, 6
    je   main_opt6
    cmp  eax, 7
    je   main_exit
    jmp  main_invalid

main_opt1:
    mov  eax, 1
    call LoadBuiltInTrace
    call RunTrace
    call Crlf
    call WaitMsg
    jmp  main_loop

main_opt2:
    mov  eax, 2
    call LoadBuiltInTrace
    call RunTrace
    call Crlf
    call WaitMsg
    jmp  main_loop

main_opt3:
    call LoadTraceFile
    jc   main_opt3_err
    call RunTrace
main_opt3_err:
    call Crlf
    call WaitMsg
    jmp  main_loop

main_opt4:
    call SelectCacheSize
    call Crlf
    call WaitMsg
    jmp  main_loop

main_opt5:
    call Crlf
    mov  edx, OFFSET msgInstr
    call WriteString
    call Crlf
    call WaitMsg
    jmp  main_loop

main_opt6:
    call RunTestSuite
    jmp  main_loop

main_invalid:
    mov  edx, OFFSET msgBadChoice
    call WriteString
    call Crlf
    call WaitMsg
    jmp  main_loop

main_exit:
    mov  edx, OFFSET msgGoodbye
    call WriteString
    call Crlf
    exit
main ENDP

END main
