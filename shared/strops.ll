target triple = "x86_64-pc-linux-gnu"

; libc
declare ptr @calloc(i64, i64) nounwind willreturn
declare void @free(ptr) nounwind
declare i64 @strlen(ptr) readonly nounwind willreturn
declare ptr @strcpy(ptr, ptr) nounwind willreturn
declare i64 @strcspn(ptr, ptr) nounwind
declare ptr @memcpy(ptr, ptr, i64)

define { ptr, i64 } @split_string(ptr %input, i8 %delim) {
    %n_delims = call i64 @char_count(ptr %input, i8 %delim)
    %n_parts = add i64 %n_delims, 1
    %n_ptrs = add i64 %n_parts, 1
    %parts = call ptr @calloc(i64 %n_ptrs, i64 8)
    %failed = icmp eq ptr %parts, null
    br i1 %failed, label %err, label %create_str_buff

create_str_buff:
    %n_input = call i64 @strlen(ptr %input)
    %buf_size = add i64 %n_input, 1
    %buf = call ptr @calloc(i64 1, i64 %buf_size)
    %failed.0 = icmp eq ptr %buf, null
    br i1 %failed.0, label %err_str_buff, label %copy

copy:
    call ptr @strcpy(ptr %buf, ptr %input)
    %first_ptr = getelementptr inbounds ptr, ptr %parts, i64 0
    store ptr %buf, ptr %first_ptr
    br label %loop

loop:
    %i = phi i64 [ 0, %copy ], [ %i.0, %loop_prolog ]
    %part = phi i64 [ 0, %copy ], [ %part.0, %loop_prolog ]
    %char_ptr = getelementptr inbounds i8, ptr %buf, i64 %i
    %char = load i8, ptr %char_ptr
    %is_end = icmp eq i8 %char, 0
    br i1 %is_end, label %end, label %check_delim

check_delim:
    %is_delim = icmp eq i8 %char, %delim
    br i1 %is_delim, label %replace_delim, label %loop_prolog

replace_delim:
    store i8 0, ptr %char_ptr
    %next_ptr = getelementptr inbounds i8, ptr %char_ptr, i64 1
    %part.1 = add i64 %part, 1
    %part_ptr = getelementptr inbounds ptr, ptr %parts, i64 %part.1
    store ptr %next_ptr, ptr %part_ptr
    br label %loop_prolog

loop_prolog:
    %part.0 = phi i64 [ %part, %check_delim ], [ %part.1, %replace_delim ]
    %i.0 = add i64 %i, 1
    br label %loop

end:
    %ret.0 = insertvalue { ptr, i64 } poison, ptr %parts, 0
    %ret.1 = insertvalue { ptr, i64 } %ret.0, i64 %n_parts, 1
    ret { ptr, i64 } %ret.1

err_str_buff:
    call void @free(ptr %buf)
    br label %err
err:
    call void @free(ptr %parts)
    ret { ptr, i64 } zeroinitializer
}

define i64 @char_count(ptr %input, i8 %target) {
entry:
    br label %loop

loop:
    %i = phi i64 [ 0, %entry ], [ %i.0, %count_char ]
    %count = phi i64 [ 0, %entry ], [ %count.0, %count_char ]
    %char_ptr = getelementptr inbounds i8, ptr %input, i64 %i
    %char = load i8, ptr %char_ptr

    %is_end = icmp eq i8 %char, 0
    br i1 %is_end, label %end, label %count_char

count_char:
    %is_target = icmp eq i8 %char, %target
    %inc = zext i1 %is_target to i64
    %count.0 = add i64 %count, %inc
    %i.0 = add i64 %i, 1
    br label %loop

end:
    ret i64 %count
}

define ptr @remove_char(ptr %input, i8 %target) {
entry:
    %n = call i64 @strlen(ptr %input)
    %n_target = call i64 @char_count(ptr %input, i8 %target)
    %n_kept = sub i64 %n, %n_target
    %buf_size = add i64 %n_kept, 1
    %buf = call ptr @calloc(i64 1, i64 %buf_size)
    %failed = icmp eq ptr %buf, null
    br i1 %failed, label %err, label %loop

loop:
    %i = phi i64 [ 0, %entry ], [ %i.next, %loop_prolog ]
    %j = phi i64 [ 0, %entry ], [ %j.next, %loop_prolog ]
    %src_ptr = getelementptr inbounds i8, ptr %input, i64 %i
    %char = load i8, ptr %src_ptr
    %is_end = icmp eq i8 %char, 0
    br i1 %is_end, label %end, label %check_target

check_target:
    %is_target = icmp eq i8 %char, %target
    br i1 %is_target, label %loop_prolog, label %store

store:
    %dst_ptr = getelementptr inbounds i8, ptr %buf, i64 %j
    store i8 %char, ptr %dst_ptr
    %j.stored = add i64 %j, 1
    br label %loop_prolog

loop_prolog:
    %j.next = phi i64 [ %j, %check_target ], [ %j.stored, %store ]
    %i.next = add i64 %i, 1
    br label %loop

end:
    ret ptr %buf

err:
    ret ptr null
}

define void @replace_char(ptr %input, i8 %target, i8 %replacement) {
entry:
    br label %loop

loop:
    %i = phi i64 [ 0, %entry ], [ %i.next, %advance ]
    %char_ptr = getelementptr inbounds i8, ptr %input, i64 %i
    %char = load i8, ptr %char_ptr
    %is_end = icmp eq i8 %char, 0
    br i1 %is_end, label %end, label %check_target

check_target:
    %is_target = icmp eq i8 %char, %target
    br i1 %is_target, label %replace, label %advance

replace:
    store i8 %replacement, ptr %char_ptr
    br label %advance

advance:
    %i.next = add i64 %i, 1
    br label %loop

end:
    ret void
}


define i64 @bounded_char_count(ptr %input, i64 %n, i8 %target) {
entry:
    br label %loop

loop:
    %i = phi i64 [ 0, %entry ], [ %i.0, %count_char ]
    %count = phi i64 [ 0, %entry ], [ %count.0, %count_char ]

    %is_end = icmp uge i64 %i, %n
    br i1 %is_end, label %end, label %count_char

count_char:
    %char_ptr = getelementptr inbounds i8, ptr %input, i64 %i
    %char = load i8, ptr %char_ptr

    %is_target = icmp eq i8 %char, %target
    %inc = zext i1 %is_target to i64

    %count.0 = add i64 %count, %inc
    %i.0 = add i64 %i, 1

    br label %loop

end:
    ret i64 %count
}

@newline = private constant [2 x i8] c"\0A\00"
%Grid = type { ptr, i64, i64 }
define %Grid @parse_grid(ptr %input) {
entry:
  %line_cnt = call i64 @char_count(ptr %input, i8 10)
  %line_len = call i64 @strcspn(ptr %input, ptr @newline)
  %line_len.real = add i64 %line_len, 1
  %raw_buff = call ptr @calloc(i64 %line_cnt, i64 %line_len)
  br label %loop

loop:
  %i = phi i64 [0, %entry], [%i.1, %loop_body]
  %cond = icmp slt i64 %i, %line_cnt
  br i1 %cond, label %loop_body, label %return
loop_body:
  
  %src_addr = mul i64 %i, %line_len.real
  %src_ptr = getelementptr i8, ptr %input, i64 %src_addr 
  %dst_addr = mul i64 %i, %line_len
  %dst_ptr = getelementptr i8, ptr %raw_buff, i64 %dst_addr

  call ptr @memcpy(ptr %dst_ptr, ptr %src_ptr, i64 %line_len)

  %i.1 = add i64 %i, 1 
  br label %loop 

return:
  %r0 = insertvalue %Grid poison, ptr %raw_buff, 0
  %r1 = insertvalue %Grid %r0, i64 %line_cnt, 1
  %r2 = insertvalue %Grid %r1, i64 %line_len, 2

  ret %Grid %r2 
}
