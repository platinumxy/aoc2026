target triple = "x86_64-pc-linux-gnu"

; libc
declare i32 @printf(ptr, ...) nounwind
declare i64 @strlen(ptr) nounwind
declare ptr @memset(ptr, i32, i64) nounwind
declare void @free(ptr) nounwind

; shared::fileio
declare ptr @load_file(ptr %path)

; shared::strops
declare { ptr, i64 } @split_string(ptr, i8)
declare ptr @remove_char(ptr, i8)

; shared::functional
declare i64 @max(ptr, ptr, i64) alwaysinline

@input_filename = private unnamed_addr constant [10 x i8] c"input.txt\00"
@part_one_format = private unnamed_addr constant [13 x i8] c"task1: %lld\0A\00"
@part_two_format = private unnamed_addr constant [13 x i8] c"task2: %lld\0A\00"

define i32 @main() { 
entry:  
  %input = call ptr @load_file(ptr @input_filename)

  %lines_packed = call { ptr, i64 } @split_string(ptr %input, i8 10)
  %lines = extractvalue { ptr, i64 } %lines_packed, 0
  %n = extractvalue { ptr, i64 } %lines_packed, 1

  %task1_result = call i64 @task1(ptr %lines, i64 %n)
  call i32 (ptr, ...) @printf(ptr @part_one_format, i64 %task1_result)

  %task2_result = call i64 @task2(ptr %input)
  call i32 (ptr, ...) @printf(ptr @part_two_format, i64 %task2_result)
  ret i32 0

}

define i64 @task1(ptr %barcodes, i64 %n) {
entry:
  %max_len = call i64 @max(ptr %barcodes, ptr @strlen, i64 %n)
  %scrach = alloca i8, i64 %max_len, align 16
  br label %loop.code
  
  ; for code in barcodes 
loop.code:
  %code_idx = phi i64 [ 0, %entry ], [ %code_idx.next, %loop_prolog.code ]
  %sum = phi i64 [ 0, %entry ], [ %sum.next, %loop_prolog.code ]
  %cond.code = icmp ult i64 %code_idx, %n
  br i1 %cond.code, label %loop_body.code, label %end

loop_prolog.code:
  %sum.next = phi i64 [ %sum.len, %add_len ], [ %sum.add, %add_i ]
  %code_idx.next = add i64 %code_idx, 1
  br label %loop.code

loop_body.code:
  %code_ptr = getelementptr ptr, ptr %barcodes, i64 %code_idx
  %code = load ptr, ptr %code_ptr
  %len = call i64 @strlen(ptr %code)
  br label %loop.i
  
  ; for i < len(code)
loop.i:
  %i = phi i64 [ 1, %loop_body.code ], [ %i.next, %loop_prolog.i ]
  %cond.i = icmp ult i64 %i, %len
  br i1 %cond.i, label %loop_body.i, label %add_len

loop_prolog.i:
  %i.next = add i64 %i, 1
  br label %loop.i

loop_body.i:
  ; zero the pattern slots
  call ptr @memset(ptr %scrach, i32 0, i64 %i)
  br label %loop.j

  ; for j in len(code)
loop.j:
  %j = phi i64 [ 0, %loop_body.i ], [ %j.next, %loop_prolog.j ]
  %cond.j = icmp ult i64 %j, %len
  br i1 %cond.j, label %loop_body.j, label %add_i

loop_prolog.j:
  %j.next = add i64 %j, 1
  br label %loop.j

loop_body.j:
  ; if code[j] == '?'
  %char.ptr = getelementptr i8, ptr %code, i64 %j 
  %char.val = load i8, ptr %char.ptr
  %cond.1 = icmp eq i8 %char.val, 63
  br i1 %cond.1, label %loop_prolog.j, label %isnt_question

isnt_question:
  %pat.idx = urem i64 %j, %i 
  %pat.ptr = getelementptr i8, ptr %scrach, i64 %pat.idx 
  %pat.val = load i8, ptr %pat.ptr
  %cond.2 = icmp eq i8 %pat.val, 0 
  br i1 %cond.2, label %set_pat, label %is_known

set_pat:
  store i8 %char.val, ptr %pat.ptr, align 1
  br label %loop_prolog.j

is_known:
  %cond.3 = icmp eq i8 %pat.val, %char.val 
  br i1 %cond.3, label %loop_prolog.j, label %loop_prolog.i 

add_i:
  %sum.add = add i64 %sum, %i
  br label %loop_prolog.code

add_len:
  %sum.len = add i64 %sum, %len
  br label %loop_prolog.code

end:
  ret i64 %sum 
}

define i64 @task2(ptr %input) {
entry:
  %barcode = call ptr @remove_char(ptr %input, i8 10)
  %failed = icmp eq ptr %barcode, null
  br i1 %failed, label %err, label %run

run:
  %single = alloca ptr, align 8
  store ptr %barcode, ptr %single
  %result = call i64 @task1(ptr %single, i64 1)
  call void @free(ptr %barcode)
  ret i64 %result

err:
  ret i64 0
}

