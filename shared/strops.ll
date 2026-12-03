target triple = "x86_64-pc-linux-gnu"

declare ptr @calloc(i64, i64) nounwind willreturn
declare void @free(ptr) nounwind
declare i64 @strlen(ptr) readonly nounwind willreturn
declare ptr @strcpy(ptr, ptr) nounwind willreturn

define ptr @split_string(ptr %input, i8 %delim, ptr %out_n) {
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
    %has_out_n = icmp ne ptr %out_n, null
    br i1 %has_out_n, label %store_len, label %ret
store_len:
    store i64 %n_parts, ptr %out_n
    br label %ret
ret:
    ret ptr %parts

err_str_buff:
    call void @free(ptr %buf)
    br label %err
err:
    call void @free(ptr %parts)
    ret ptr null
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
