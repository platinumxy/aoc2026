target triple = "x86_64-pc-linux-gnu"

%indexed_value = type { i64, i64 }

; libc
declare ptr @calloc(i64, i64) nounwind willreturn
declare i32 @printf(ptr, ...) nounwind
declare void @exit(i32) nounwind noreturn

define ptr @sort_i16_with_indices(ptr %values, i64 %n) {
entry:
    %empty = icmp eq i64 %n, 0
    br i1 %empty, label %empty_result, label %allocate

empty_result:
    ret ptr null

allocate:
    %sorted = call ptr @calloc(i64 %n, i64 16)
    %failed = icmp eq ptr %sorted, null
    br i1 %failed, label %error, label %initialize

initialize:
    br label %initialize_loop

initialize_loop:
    %init_i = phi i64 [ 0, %initialize ], [ %init_i.0, %initialize_body ]
    %init_done = icmp uge i64 %init_i, %n
    br i1 %init_done, label %sort_loop, label %initialize_body

initialize_body:
    %source_ptr = getelementptr inbounds i16, ptr %values, i64 %init_i
    %source = load i16, ptr %source_ptr
    %value = zext i16 %source to i64
    %value_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 %init_i, i32 0
    %index_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 %init_i, i32 1
    store i64 %value, ptr %value_ptr
    store i64 %init_i, ptr %index_ptr
    %init_i.0 = add i64 %init_i, 1
    br label %initialize_loop

sort_loop:
    %i = phi i64 [ 1, %initialize_loop ], [ %i.0, %sort_advance ]
    %sort_done = icmp uge i64 %i, %n
    br i1 %sort_done, label %return_sorted, label %sort_item

sort_item:
    %key_value_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 %i, i32 0
    %key_index_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 %i, i32 1
    %key_value = load i64, ptr %key_value_ptr
    %key_index = load i64, ptr %key_index_ptr
    br label %shift_loop

shift_loop:
    %j = phi i64 [ %i, %sort_item ], [ %j.0, %shift_item ]
    %has_previous = icmp ugt i64 %j, 0
    br i1 %has_previous, label %check_previous, label %insert_item

check_previous:
    %j.0 = sub i64 %j, 1
    %prev_value_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 %j.0, i32 0
    %prev_value = load i64, ptr %prev_value_ptr
    %should_shift = icmp sgt i64 %prev_value, %key_value
    br i1 %should_shift, label %shift_item, label %insert_item

shift_item:
    %prev_index_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 %j.0, i32 1
    %prev_index = load i64, ptr %prev_index_ptr
    %current_value_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 %j, i32 0
    %current_index_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 %j, i32 1
    store i64 %prev_value, ptr %current_value_ptr
    store i64 %prev_index, ptr %current_index_ptr
    br label %shift_loop

insert_item:
    %insert_value_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 %j, i32 0
    %insert_index_ptr = getelementptr inbounds %indexed_value, ptr %sorted, i64 %j, i32 1
    store i64 %key_value, ptr %insert_value_ptr
    store i64 %key_index, ptr %insert_index_ptr
    br label %sort_advance

sort_advance:
    %i.0 = add i64 %i, 1
    br label %sort_loop

return_sorted:
    ret ptr %sorted

error:
    ret ptr null
}

@panic_fmt = private unnamed_addr constant [25 x i8] c"Something went wrong %d\0A\00"
define void @panic(i32 %err_code) noreturn {
  call i32 @printf(ptr @panic_fmt, i32 %err_code) 
  call void @exit(i32 %err_code)
  unreachable
}
