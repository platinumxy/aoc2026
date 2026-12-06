target triple = "x86_64-pc-linux-gnu"

; libc
declare i32 @atoi(ptr)
declare i32 @snprintf(ptr, i64, ptr, ...)
declare void @replace_char(ptr, i8, i8)
declare i64 @strlen(ptr) readonly nounwind willreturn
declare i32 @printf(ptr, ...) nounwind

; shared::set
%Set = type { i64, ptr, i64, ptr, i64 }
declare noalias %Set* @set_new(i64 %elm_size, ptr %cmp_func) nounwind willreturn
declare void @set_insert(%Set* nocapture %set, ptr nocapture %element)
declare i1 @set_pop(%Set* nocapture %set, ptr nocapture %element)
declare i64 @set_sum(%Set* nocapture %set)
declare i1 @set_contains(%Set* nocapture %set, ptr nocapture %element)
declare void @set_free(%Set* nocapture %set) nounwind willreturn
declare i32 @default_cmp_i64(ptr %lhs.ptr, ptr %rhs.ptr)

; shared::strops
declare { ptr, i64 } @split_string(ptr, i8)

@test_input = private unnamed_addr constant [34 x i8] c"[9] [*9] [/2] [1->9] [oct] [bksp]\00"
@input = private unnamed_addr constant [50 x i8] c"[9] [0->2] [1->9] [*7] [bksp] [/2] [*8] [4] [oct]\00"
@part_one_format = private unnamed_addr constant [13 x i8] c"task1: %lld\0A\00"
@part_two_format = private unnamed_addr constant [13 x i8] c"task2: %lld\0A\00"
@itoa_decimal_format = private unnamed_addr constant [3 x i8] c"%d\00"
@itoa_octal_format = private unnamed_addr constant [3 x i8] c"%o\00"

; llvm intrinsics
declare void @llvm.memmove.p0.p0.i64(ptr nocapture writeonly, ptr nocapture readonly, i64, i1 immarg)

define ptr @itoa(i32 %value, ptr %buffer, i64 %base) {
entry:
    %is_octal = icmp eq i64 %base, 8
    br i1 %is_octal, label %octal, label %decimal
decimal:
    %decimal_result = call i32 (ptr, i64, ptr, ...) @snprintf(
        ptr %buffer, i64 32, ptr @itoa_decimal_format, i32 %value)
    ret ptr %buffer
octal:
    %octal_result = call i32 (ptr, i64, ptr, ...) @snprintf(
        ptr %buffer, i64 32, ptr @itoa_octal_format, i32 %value)
    ret ptr %buffer
}

define i32 @main() {
    %packed_split = call { ptr, i64 } @split_string(ptr @input, i8 32)
    %instrs = extractvalue { ptr, i64 } %packed_split, 0
    %n = extractvalue { ptr, i64 } %packed_split, 1
    
    %task1_result = call i64 @task1(ptr %instrs, i64 %n)
    call i32 (ptr, ...) @printf(ptr @part_one_format, i64 %task1_result)
    
    %task2_result = call i64 @task2(ptr %instrs, i64 %n)
    call i32 (ptr, ...) @printf(ptr @part_two_format, i64 %task2_result)
    ret i32 0
}

define void @preform_instr(ptr %val.ptr, ptr %instr.ptr) { 
    %fchar = load i8, ptr %val.ptr
    %cond.0 = icmp eq i8 %fchar, 0
    br i1 %cond.0, label %zero, label %get_len
zero:
    store i8 48, ptr %val.ptr
    br label %get_len
get_len:
    %val.len = call i64 @strlen(ptr %val.ptr)
    %val.int = call i32 @atoi(ptr %val.ptr)
    %instr.len = call i64 @strlen(ptr %instr.ptr)
    %cond.1 = icmp eq i64 %instr.len, 3 
    br i1 %cond.1, label %numeric, label %oct_check

numeric:
    ; load the ascii-number 
    %digit.ptr = getelementptr inbounds i8, ptr %instr.ptr, i64 1
    %digit = load i8, ptr %digit.ptr
    %append.ptr = getelementptr inbounds i8, ptr %val.ptr, i64 %val.len
    store i8 %digit, ptr %append.ptr
    %terminator.idx = add i64 %val.len, 1
    %terminator.ptr = getelementptr inbounds i8, ptr %val.ptr, i64 %terminator.idx
    store i8 0, ptr %terminator.ptr
    ret void

oct_check:
    %cond.octlen = icmp eq i64 %instr.len, 5 
    br i1 %cond.octlen, label %oct, label %arithmetic_check
oct:
    %int = call i32 @atoi(ptr %val.ptr)
    call ptr @itoa(i32 %int, ptr %val.ptr, i64 8)
    ret void

arithmetic_check:
    %cond.arith = icmp eq i64 %instr.len, 4 
    br i1 %cond.arith, label %arith, label %bksp_check
arith:
    %op.ptr = getelementptr inbounds i8, ptr %instr.ptr, i64 1
    %num.ptr = getelementptr inbounds i8, ptr %instr.ptr, i64 2

    %op = load i8, ptr %op.ptr
    %num.ascii = load i8, ptr %num.ptr
    %num.int = call i32 @atoi(ptr %num.ptr)

    %cond.add = icmp eq i8 %op, 42 ; *
    br i1 %cond.add, label %mul, label %div
mul:
    %mul.result = mul i32 %val.int, %num.int
    call ptr @itoa(i32 %mul.result, ptr %val.ptr, i64 10)
    ret void
div:
    %div.result = sdiv i32 %val.int, %num.int
    call ptr @itoa(i32 %div.result, ptr %val.ptr, i64 10)
    ret void 

bksp_check:
    %ffchar.ptr = getelementptr inbounds i8, ptr %instr.ptr, i64 1 
    %ffchar = load i8, ptr %ffchar.ptr
    %cond.bksp = icmp eq i8 %ffchar, 98 ; b
    br i1 %cond.bksp, label %bksp, label %replace 

bksp:
    %last_char = sub i64 %val.len, 1
    %truncate.ptr = getelementptr inbounds i8, ptr %val.ptr, i64 %last_char
    store i8 0, ptr %truncate.ptr
    ret void

replace:
    %replacement.ptr = getelementptr inbounds i8, ptr %instr.ptr, i64 4
    %replacement.char = load i8, ptr %replacement.ptr
    call void @replace_char(ptr %val.ptr, i8 %ffchar, i8 %replacement.char)
    ret void
}

define i64 @task1(ptr %instrs, i64 %n) {
entry: 
    %scratch = alloca [32 x i8]
    %scratch.ptr = getelementptr inbounds [32 x i8], ptr %scratch, i64 0, i64 0
    %scratch.end = getelementptr inbounds i8, ptr %scratch.ptr, i64 1
    %number.ptr = alloca i64

    %seen = call %Set* @set_new(i64 8, ptr @default_cmp_i64)
    store i64 0, ptr %number.ptr
    call void @set_insert(%Set* %seen, ptr %number.ptr)

    br label %i.loop
i.loop:
    %i = phi i64 [ 0, %entry ], [ %i.next, %i.end ]
    %i.more = icmp ult i64 %i, %n
    br i1 %i.more, label %i.body, label %calc_sum
i.body:
    %instr.i.ptr = getelementptr inbounds ptr, ptr %instrs, i64 %i
    %instr.i = load ptr, ptr %instr.i.ptr
    store i8 48, ptr %scratch.ptr
    store i8 0, ptr %scratch.end
    call void @preform_instr(ptr %scratch.ptr, ptr %instr.i)
    %value.i.i32 = call i32 @atoi(ptr %scratch.ptr)
    %value.i = sext i32 %value.i.i32 to i64
    store i64 %value.i, ptr %number.ptr
    call void @set_insert(%Set* %seen, ptr %number.ptr)

    br label %j.loop
j.loop:
    %j = phi i64 [ 0, %i.body ], [ %j.next, %j.end ]
    %j.more = icmp ult i64 %j, %n
    br i1 %j.more, label %j.body, label %i.end
j.body:
    %instr.j.ptr = getelementptr inbounds ptr, ptr %instrs, i64 %j
    %instr.j = load ptr, ptr %instr.j.ptr
    store i8 48, ptr %scratch.ptr
    store i8 0, ptr %scratch.end
    call void @preform_instr(ptr %scratch.ptr, ptr %instr.i)
    call void @preform_instr(ptr %scratch.ptr, ptr %instr.j)
    %value.j.i32 = call i32 @atoi(ptr %scratch.ptr)
    %value.j = sext i32 %value.j.i32 to i64
    store i64 %value.j, ptr %number.ptr
    call void @set_insert(%Set* %seen, ptr %number.ptr)

    br label %k.loop
k.loop:
    %k = phi i64 [ 0, %j.body ], [ %k.next, %k.end ]
    %k.more = icmp ult i64 %k, %n
    br i1 %k.more, label %k.body, label %j.end
k.body:
    %instr.k.ptr = getelementptr inbounds ptr, ptr %instrs, i64 %k
    %instr.k = load ptr, ptr %instr.k.ptr
    store i8 48, ptr %scratch.ptr
    store i8 0, ptr %scratch.end
    call void @preform_instr(ptr %scratch.ptr, ptr %instr.i)
    call void @preform_instr(ptr %scratch.ptr, ptr %instr.j)
    call void @preform_instr(ptr %scratch.ptr, ptr %instr.k)
    %value.k.i32 = call i32 @atoi(ptr %scratch.ptr)
    %value.k = sext i32 %value.k.i32 to i64
    store i64 %value.k, ptr %number.ptr
    call void @set_insert(%Set* %seen, ptr %number.ptr)

    br label %k.end
k.end:
    %k.next = add i64 %k, 1
    br label %k.loop
j.end:
    %j.next = add i64 %j, 1
    br label %j.loop
i.end:
    %i.next = add i64 %i, 1
    br label %i.loop

calc_sum:
    %result = call i64 @set_sum(%Set* %seen)
    call void @set_free(%Set* %seen)
    ret i64 %result
}


define i64 @task2(ptr %instrs, i64 %n) {
    %scratch = alloca [16 x i8]
    %scratch.ptr = getelementptr inbounds [16 x i8], ptr %scratch, i64 0, i64 0
    
    %current_str = alloca [16 x i8]
    %current_str.ptr = getelementptr inbounds [16 x i8], ptr %current_str, i64 0, i64 0


    %number.ptr = alloca i64
    %new_value.ptr = alloca i64

    %seen = call %Set* @set_new(i64 8, ptr @default_cmp_i64)
    %to_visit = call %Set* @set_new(i64 8, ptr @default_cmp_i64)
    store i64 0, ptr %number.ptr
    call void @set_insert(%Set* %seen, ptr %number.ptr)
    call void @set_insert(%Set* %to_visit, ptr %number.ptr)
    br label %visit_loop

visit_loop:
    %has.value = call i1 @set_pop(%Set* %to_visit, ptr %number.ptr)
    br i1 %has.value, label %visit, label %done

visit:
    %value = load i64, ptr %number.ptr
    %value.i32 = trunc i64 %value to i32
    call void @itoa(i32 %value.i32, ptr %current_str.ptr, i64 10) 

    br label %loop_i
loop_i:
    %i = phi i64 [ 0, %visit ], [ %i.next, %loop_i.end ]
    ; must refresh the statch after each iter
    call void @llvm.memmove.p0.p0.i64(ptr %scratch.ptr, ptr %current_str.ptr, i64 16, i1 false)
    %i.more = icmp ult i64 %i, %n
    br i1 %i.more, label %loop_i.body, label %visit_end
loop_i.body:
    %instr.i.ptr = getelementptr inbounds ptr, ptr %instrs, i64 %i
    %instr.i = load ptr, ptr %instr.i.ptr
    call void @preform_instr(ptr %scratch.ptr, ptr %instr.i)
    %new_value.i32 = call i32 @atoi(ptr %scratch.ptr)
    %new_value = sext i32 %new_value.i32 to i64
    store i64 %new_value, ptr %new_value.ptr
    %been_seen.0 = call i1 @set_contains(%Set* %seen, ptr %new_value.ptr)
    %been_seen.1 = icmp ugt i64 %new_value, 9999
    %been_seen = or i1 %been_seen.0, %been_seen.1
    br i1 %been_seen, label %loop_i.end, label %new
new:
    call void @set_insert(%Set* %seen, ptr %new_value.ptr)
    call void @set_insert(%Set* %to_visit, ptr %new_value.ptr)
    br label %loop_i.end

loop_i.end:
    %i.next = add i64 %i, 1
    br label %loop_i
visit_end:
    br label %visit_loop

done:
    %result = call i64 @set_sum(%Set* %seen)
    call void @set_free(%Set* %seen)
    call void @set_free(%Set* %to_visit)
    ret i64 %result
}
