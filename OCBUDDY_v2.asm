.MODEL SMALL
.STACK 100H

; ==========================================
; MACROS (TAHMID)
; ==========================================
PRINT_STR MACRO msg
    PUSH AX
    PUSH DX
    LEA DX, msg
    MOV AH, 09H
    INT 21H
    POP DX
    POP AX
ENDM

.DATA
;=======================================================================================
; 1. MOCK COMPONENT ARRAYS (TAHMID)
; Parallel DW arrays: Index 0 = Tier 1, Index 2 = Tier 2, Index 4 = Tier 3
;=======================================================================================


CPU_CLK     DW 200, 300, 400    ; Mock Base Clocks
CPU_HEAT    DW 35,  45,  55     ; Mock Base Heat (C)
CPU_WATT    DW 45,  65,  95     ; Mock Base Wattage (W)

GPU_CLK     DW 150, 250, 350
GPU_HEAT    DW 40,  50,  60
GPU_WATT    DW 75,  120, 180

RAM_CLK     DW 100, 150, 200
RAM_HEAT    DW 10,  15,  20
RAM_WATT    DW 10,  15,  25
                                        
                                        
;=======================================================================================
; 2. SHARED SYSTEM VARIABLES
;=======================================================================================


; --- Written by Member 1 (Component Selection) ---
SEL_CPU_CLK  DW 200
SEL_CPU_HEAT DW 35
SEL_CPU_WATT DW 45

SEL_GPU_CLK  DW 150
SEL_GPU_HEAT DW 40
SEL_GPU_WATT DW 75

SEL_RAM_CLK  DW 100
SEL_RAM_HEAT DW 10
SEL_RAM_WATT DW 10

; --- Written by Member 1 (TAHMID) & Restored by Member 3 (Stack) ---
OC_CLK_OFFSET DW 0              ; Added clock boost (e.g., 0 to 200)
OC_VOLTAGE    DW 100            ; Scaled voltage (100 = 1.00V, 125 = 1.25V)
FAN_SPEED     DW 50             ; Cooling fan % (10 to 100)

; --- Constants & Outputs for Member 2 (Kabbo) and Member 3 (Labib) ---
PSU_LIMIT     DW 400            ; Max PSU wattage before shutdown
MAX_SAFE_TEMP DW 95             ; Max safe temp before thermal crash
TOTAL_HEAT    DW 0              ; Kabbo stores calculated heat here
TOTAL_WATT    DW 0              ; Kabbo stores calculated wattage here
CRASH_FLAG    DB 0              ; Kabbo sets: 0=OK, 1=Thermal Crash, 2=PSU Shutdown
BENCH_SCORE   DW 0              ; Labib stores final benchmark score here


;=======================================================================================
; 3. UI STRINGS (TAHMID)
;=======================================================================================

CRLF        DB 13,10,'$'

BANNER      DB 13,10,'========================================',13,10
            DB '       OCbuddy : Benchmark Tester       ',13,10
            DB '========================================',13,10,'$'

MAIN_MENU   DB 13,10, '--- MAIN MENU ---',13,10
            DB '1. Select Hardware (CPU / GPU / RAM)',13,10
            DB '2. Open OC Tuner (Clock / Voltage / Fan)',13,10
            DB '3. View Current Build & OC Profile',13,10
            DB '4. Run Benchmark & Stress Test',13,10
            DB '5. Exit',13,10
            DB 'Choose option (1-5): $'

CPU_PROMPT  DB 13,10,'Select CPU:',13,10
            DB '  1. Intelli Core I3 (Clk:200, Heat:35, 45W)',13,10
            DB '  2. Intelli Core I5 (Clk:300, Heat:45, 65W)',13,10
            DB '  3. Intelli Core I7 (Clk:400, Heat:55, 95W)',13,10
            DB 'Choice (1-3): $'

GPU_PROMPT  DB 13,10,'Select GPU:',13,10
            DB '  1. nVIDEON GTX-1000 (Clk:150, Heat:40, 75W)',13,10
            DB '  2. nVIDEON RTX-3000 (Clk:250, Heat:50, 120W)',13,10
            DB '  3. nVIDEON RTX-5000 (Clk:350, Heat:60, 180W)',13,10
            DB 'Choice (1-3): $'

RAM_PROMPT  DB 13,10,'Select RAM:',13,10
            DB '  1. Cruseair  8GB  (Clk:100, Heat:10, 10W)',13,10
            DB '  2. Letac     16GB (Clk:150, Heat:15, 15W)',13,10
            DB '  3. F.Skill   32GB (Clk:200, Heat:20, 25W)',13,10
            DB 'Choice (1-3): $'



TUNE_HDR    DB 13,10,'--- OC TUNER (Type number & press Enter) ---',13,10,'$'

ASK_CLK     DB 'Clock Speed Offset (e.g. 0-200): $'

ASK_VOLT    DB 13,10,'Core Voltage x100 (e.g. 120 = 1.20V): $'

ASK_FAN     DB 13,10,'Fan Speed % (e.g. 10-100): $'



SUM_HDR     DB 13,10,'--- CURRENT PROFILE ---',13,10,'$'

LBL_CPU     DB 'CPU Base Clock : $'

LBL_GPU     DB 13,10,'GPU Base Clock : $'

LBL_RAM     DB 13,10,'RAM Base Clock : $'

LBL_OC      DB 13,10,'OC Clock Boost : +$'

LBL_VOLT    DB 13,10,'Core Voltage   : $'

LBL_FAN     DB 13,10,'Fan Speed (%)  : $'

LBL_SAVED   DB 13,10,'[Profile Updated]',13,10,'$'



ERR_CHOICE  DB 13,10, 'Invalid choice! Try again: $'

STUB_MSG    DB 13,10, '[Waiting for Member 2 & Member 3 modules...]',13,10,'$'

; --- Member 2 (Kabbo) UI Strings ---
M2_HDR      DB 13,10,'--- THERMAL & PSU REPORT ---',13,10,'$'
M2_TEMP     DB 'System Temp   : $'
M2_TEMP_U   DB ' C (Max: $'
M2_WATT     DB 13,10,'Power Draw    : $'
M2_WATT_U   DB ' W (PSU: $'
M2_CLOSE    DB ')$'
M2_STAT     DB 13,10,'System Status : $'
M2_OK       DB 'STABLE',13,10,'$'
M2_THERM    DB 'OVERHEAT! (Thermal Crash)',13,10,'$'
M2_PSU      DB 'OVERLOAD! (PSU Shutdown)',13,10,'$'




.CODE
MAIN PROC
    ; Initialize DS
    MOV AX, @DATA
    MOV DS, AX

    PRINT_STR BANNER

MENU_LOOP:
    PRINT_STR MAIN_MENU
    MOV AH,01H
    INT 21H

    CMP AL,'1'
    JNE CHK_OPT2
    CALL SELECT_COMPONENTS
    JMP MENU_LOOP

CHK_OPT2:
    CMP AL,'2'
    JNE CHK_OPT3
    CALL OC_TUNER_MENU
    JMP MENU_LOOP

CHK_OPT3:
    CMP AL,'3'
    JNE CHK_OPT4
    CALL DISPLAY_PROFILE
    JMP MENU_LOOP

CHK_OPT4:
    CMP AL,'4'
    JNE CHK_OPT5
    CALL CALC_THERMAL_AND_PSU       ; Member 2 (Kabbo)
    CALL RUN_BENCHMARK_AND_STACK    ; Member 3 (Labib)
    JMP MENU_LOOP

CHK_OPT5:
    CMP AL,'5'
    JE EXIT_PROG
    PRINT_STR ERR_CHOICE
    JMP MENU_LOOP

EXIT_PROG:
    ; Exit to DOS
    MOV AX, 4C00H
    INT 21H
MAIN ENDP

; ==========================================
; MEMBER 1 PROCEDURES (UI & ARRAYS)
; ==========================================

; --- Feature 1: Component Selection from Arrays ---
SELECT_COMPONENTS PROC
    PUSH AX
    PUSH BX

    ; 1. Select CPU
    PRINT_STR CPU_PROMPT
    CALL GET_CHOICE_1_TO_3          ; Returns array byte offset (0, 2, or 4) in BX
    MOV AX,CPU_CLK[BX]
    MOV SEL_CPU_CLK,AX
    MOV AX,CPU_HEAT[BX]
    MOV SEL_CPU_HEAT,AX
    MOV AX,CPU_WATT[BX]
    MOV SEL_CPU_WATT,AX

    ; 2. Select GPU
    PRINT_STR GPU_PROMPT
    CALL GET_CHOICE_1_TO_3
    MOV AX,GPU_CLK[BX]
    MOV SEL_GPU_CLK,AX
    MOV AX,GPU_HEAT[BX]
    MOV SEL_GPU_HEAT,AX
    MOV AX,GPU_WATT[BX]
    MOV SEL_GPU_WATT,AX

    ; 3. Select RAM
    PRINT_STR RAM_PROMPT
    CALL GET_CHOICE_1_TO_3
    MOV AX,RAM_CLK[BX]
    MOV SEL_RAM_CLK,AX
    MOV AX,RAM_HEAT[BX]
    MOV SEL_RAM_HEAT,AX
    MOV AX,RAM_WATT[BX]
    MOV SEL_RAM_WATT,AX

    PRINT_STR LBL_SAVED
    POP BX
    POP AX
    RET
SELECT_COMPONENTS ENDP

; --- Feature 2: OC Tuner Menu ---
OC_TUNER_MENU PROC
    PUSH AX

    PRINT_STR TUNE_HDR

    PRINT_STR ASK_CLK
    CALL READ_NUM
    MOV OC_CLK_OFFSET,AX

    PRINT_STR ASK_VOLT
    CALL READ_NUM
    MOV OC_VOLTAGE,AX

    PRINT_STR ASK_FAN
    CALL READ_NUM
    MOV FAN_SPEED,AX

    PRINT_STR LBL_SAVED
    POP AX
    RET
OC_TUNER_MENU ENDP

; --- Display Current Selected Hardware & OC Values ---
DISPLAY_PROFILE PROC
    PUSH AX

    PRINT_STR SUM_HDR

    PRINT_STR LBL_CPU
    MOV AX,SEL_CPU_CLK
    CALL PRINT_NUM

    PRINT_STR LBL_GPU
    MOV AX,SEL_GPU_CLK
    CALL PRINT_NUM

    PRINT_STR LBL_RAM
    MOV AX,SEL_RAM_CLK
    CALL PRINT_NUM

    PRINT_STR LBL_OC
    MOV AX,OC_CLK_OFFSET
    CALL PRINT_NUM

    PRINT_STR LBL_VOLT
    MOV AX,OC_VOLTAGE
    CALL PRINT_NUM

    PRINT_STR LBL_FAN
    MOV AX,FAN_SPEED
    CALL PRINT_NUM

    PRINT_STR CRLF
    POP AX
    RET
DISPLAY_PROFILE ENDP

; --- Helper: Reads '1'-'3', returns word array offset (0, 2, 4) in BX ---
GET_CHOICE_1_TO_3 PROC
    PUSH AX
RETRY_13:
    MOV AH,01H
    INT 21H
    CMP AL,'1'
    JL BAD_13
    CMP AL,'3'
    JG BAD_13
    SUB AL,'1' ; Convert 1,2,3 to 0,1,2
    MOV BL,2
    MUL BL     ; Multiply by 2 for DW array indexing (AX = AL * 2)
    MOV BX,AX
    POP AX
    RET
BAD_13:
    PRINT_STR ERR_CHOICE
    JMP RETRY_13
GET_CHOICE_1_TO_3 ENDP

; --- Helper: Reads multi-digit integer from keyboard, returns in AX ---
READ_NUM PROC
    PUSH BX
    PUSH CX
    PUSH DX
    MOV BX,0                       ; Accumulator = 0
READ_LOOP:
    MOV AH,01H
    INT 21H
    CMP AL,0DH                     ; Enter key pressed?
    JE READ_DONE
    CMP AL,'0'
    JL READ_LOOP                    ; Ignore non-digits
    CMP AL,'9'
    JG READ_LOOP
    SUB AL,'0'
    MOV AH,0
    MOV CX,AX                      ; Save digit in CX
    MOV AX,BX
    MOV DX,10
    MUL DX                          ; AX = BX * 10
    ADD AX,CX                      ; AX = (BX * 10) + digit
    MOV BX,AX
    JMP READ_LOOP
READ_DONE:
    MOV AX,BX
    POP DX
    POP CX
    POP BX
    RET
READ_NUM ENDP

; --- Helper: Prints unsigned 16-bit number in AX ---
PRINT_NUM PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    MOV CX,0
    MOV BX,10
PN_DIV:
    MOV DX,0
    DIV BX                          ; AX = AX / 10, DX = remainder
    PUSH DX
    INC CX
    CMP AX,0
    JNE PN_DIV
PN_OUT:
    POP DX
    ADD DL,'0'
    MOV AH,02H
    INT 21H
    LOOP PN_OUT
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PRINT_NUM ENDP

; ==========================================
; MEMBER 2 (KABBO): THERMAL & PSU MATH ENGINE
; ==========================================
; Formulas:
;   TOTAL_WATT = ((CPU_W + GPU_W + RAM_W) * OC_VOLTAGE) / 100 + (OC_CLK_OFFSET / 2)
;   TOTAL_HEAT = (CPU_H + GPU_H + RAM_H) / 2 + (OC_CLK_OFFSET / 4)
;                + (OC_VOLTAGE / 4) - (FAN_SPEED / 3)   [min 25 C]
; Crash Flag:
;   0 = Stable, 1 = Thermal Crash, 2 = PSU Shutdown
CALC_THERMAL_AND_PSU PROC
    PUSH AX
    PUSH BX
    PUSH DX

    ; -------------------------------------------------
    ; 1. Calculate TOTAL_WATT
    ; -------------------------------------------------
    MOV AX, SEL_CPU_WATT
    ADD AX, SEL_GPU_WATT
    ADD AX, SEL_RAM_WATT            ; AX = Base Wattage

    MOV BX, OC_VOLTAGE
    MUL BX                          ; DX:AX = Base Wattage * OC_VOLTAGE
    MOV BX, 100
    DIV BX                          ; AX = (Base Wattage * OC_VOLTAGE) / 100
    MOV TOTAL_WATT, AX              ; Store voltage-scaled wattage

    MOV AX, OC_CLK_OFFSET
    MOV DX, 0
    MOV BX, 2
    DIV BX                          ; AX = OC_CLK_OFFSET / 2
    ADD TOTAL_WATT, AX              ; Add extra wattage from clock boost

    ; -------------------------------------------------
    ; 2. Calculate TOTAL_HEAT
    ; -------------------------------------------------
    MOV AX, SEL_CPU_HEAT
    ADD AX, SEL_GPU_HEAT
    ADD AX, SEL_RAM_HEAT            ; AX = Base Heat
    MOV DX, 0
    MOV BX, 2
    DIV BX                          ; AX = Base Heat / 2
    MOV TOTAL_HEAT, AX

    MOV AX, OC_CLK_OFFSET
    MOV DX, 0
    MOV BX, 4
    DIV BX                          ; AX = OC_CLK_OFFSET / 4
    ADD TOTAL_HEAT, AX              ; Add heat from clock boost

    MOV AX, OC_VOLTAGE
    MOV DX, 0
    MOV BX, 4
    DIV BX                          ; AX = OC_VOLTAGE / 4
    ADD TOTAL_HEAT, AX              ; Add heat from voltage

    MOV AX, FAN_SPEED
    MOV DX, 0
    MOV BX, 3
    DIV BX                          ; AX = FAN_SPEED / 3 (fan cooling)

    MOV BX, TOTAL_HEAT
    SUB BX, AX                      ; Subtract fan cooling from heat
    CMP BX, 25                      ; Keep temp at least 25 C (room temp)
    JGE M2_SAVE_HEAT
    MOV BX, 25

M2_SAVE_HEAT:
    MOV TOTAL_HEAT, BX

    ; -------------------------------------------------
    ; 3. Compare against limits & set CRASH_FLAG
    ; -------------------------------------------------
    MOV CRASH_FLAG, 0               ; Default: 0 = Stable

    MOV AX, TOTAL_WATT
    CMP AX, PSU_LIMIT
    JG M2_PSU_CRASH                 ; If wattage > PSU_LIMIT -> PSU Shutdown

    MOV AX, TOTAL_HEAT
    CMP AX, MAX_SAFE_TEMP
    JG M2_THERM_CRASH               ; If heat > MAX_SAFE_TEMP -> Thermal Crash
    JMP M2_REPORT

M2_PSU_CRASH:
    MOV CRASH_FLAG, 2               ; 2 = PSU Shutdown
    JMP M2_REPORT

M2_THERM_CRASH:
    MOV CRASH_FLAG, 1               ; 1 = Thermal Crash

    ; -------------------------------------------------
    ; 4. Display Thermal & PSU Report
    ; -------------------------------------------------
M2_REPORT:
    PRINT_STR M2_HDR

    PRINT_STR M2_TEMP
    MOV AX, TOTAL_HEAT
    CALL PRINT_NUM
    PRINT_STR M2_TEMP_U
    MOV AX, MAX_SAFE_TEMP
    CALL PRINT_NUM
    PRINT_STR M2_CLOSE

    PRINT_STR M2_WATT
    MOV AX, TOTAL_WATT
    CALL PRINT_NUM
    PRINT_STR M2_WATT_U
    MOV AX, PSU_LIMIT
    CALL PRINT_NUM
    PRINT_STR M2_CLOSE

    PRINT_STR M2_STAT
    CMP CRASH_FLAG, 0
    JNE M2_CHK_THERM
    PRINT_STR M2_OK
    JMP M2_DONE

M2_CHK_THERM:
    CMP CRASH_FLAG, 1
    JE M2_SHOW_THERM
    PRINT_STR M2_PSU
    JMP M2_DONE

M2_SHOW_THERM:
    PRINT_STR M2_THERM

M2_DONE:
    POP DX
    POP BX
    POP AX
    RET
CALC_THERMAL_AND_PSU ENDP

; ==========================================
; MEMBER 3 (LABIB): BENCHMARK & STACK RECOVERY
; ==========================================
RUN_BENCHMARK_AND_STACK PROC
    ; TODO (Labib):
    ; 1. If CRASH_FLAG == 0: PUSH OC_CLK_OFFSET, OC_VOLTAGE, FAN_SPEED as last stable
    ;    profile, calculate BENCH_SCORE, and print it using PRINT_NUM.
    ; 2. If CRASH_FLAG != 0: Print crash reason and POP last stable profile back
    ;    into OC_CLK_OFFSET, OC_VOLTAGE, FAN_SPEED.
    RET
RUN_BENCHMARK_AND_STACK ENDP

END MAIN
