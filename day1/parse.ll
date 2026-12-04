target triple = "x86_64-pc-linux-gnu"

declare i32 @atoi(ptr) nounwind willreturn
declare ptr @calloc(i64, i64) nounwind willreturn

; shared::fileio
declare ptr @load_file(ptr)

; shared::strops
declare { ptr, i64 } @split_string(ptr, i8)
declare void @imap_inplace(ptr, ptr, i64)

; shared::utils
declare ptr @sort_i16_with_indices(ptr %values, i64 %value_count)

@input_filename = private unnamed_addr constant [10 x i8] c"input.txt\00"
@parsed_values = private unnamed_addr global ptr null
@parsed_count = private unnamed_addr global i64 0
@frequencies = private unnamed_addr global [1000 x i16] zeroinitializer

define ptr @parse_input() {
entry:
    %file = call ptr @load_file(ptr @input_filename)
    %file_failed = icmp eq ptr %file, null
    br i1 %file_failed, label %error, label %split

split:
    %result = call { ptr, i64 } @split_string(ptr %file, i8 10)
    %lines = extractvalue { ptr, i64 } %result, 0
    %n = extractvalue { ptr, i64 } %result, 1
    %lines_failed = icmp eq ptr %lines, null
    br i1 %lines_failed, label %error, label %parse

parse:
    %ok = call i1 @build_int_tbl(ptr %lines, i64 %n)
    br i1 %ok, label %fill_freq, label %error

fill_freq:
    call void @build_freq_tbl()
    %sorted = call ptr @sort_i16_with_indices(ptr @frequencies, i64 1000)
    %sorted_failed = icmp eq ptr %sorted, null
    br i1 %sorted_failed, label %error, label %done

done:
    ret ptr %sorted

error:
    ret ptr null
}

define i1 @build_int_tbl(ptr %lines, i64 %n) {
entry:
    %values = call ptr @calloc(i64 %n, i64 2)
    store ptr %values, ptr @parsed_values
    %failed = icmp eq ptr %values, null
    br i1 %failed, label %error, label %map

map:
    store i64 %n, ptr @parsed_count
    call void @imap_inplace(ptr %lines, ptr @map_str_to_i16, i64 %n)
    ret i1 1

error:
    ret i1 0
}

define void @build_freq_tbl() {
entry:
    %values = load ptr, ptr @parsed_values
    %n = load i64, ptr @parsed_count
    br label %loop_prelude

loop_prelude:
    %i = phi i64 [ 0, %entry ], [ %i.0, %loop ]
    %more = icmp ult i64 %i, %n
    br i1 %more, label %loop, label %return

loop:
    %value_ptr = getelementptr inbounds i16, ptr %values, i64 %i
    %value = load i16, ptr %value_ptr
    %idx = zext i16 %value to i64
    %freq_ptr = getelementptr inbounds [1000 x i16], ptr @frequencies, i64 0, i64 %idx
    %freq = load i16, ptr %freq_ptr
    %freq_next = add i16 %freq, 1
    store i16 %freq_next, ptr %freq_ptr
    %i.0 = add i64 %i, 1
    br label %loop_prelude

return:
    ret void
}

define internal void @map_str_to_i16(i64 %i, ptr %line) alwaysinline {
    %values = load ptr, ptr @parsed_values
    %value = call i32 @atoi(ptr %line)
    %value_i16 = trunc i32 %value to i16
    %value_ptr = getelementptr inbounds i16, ptr %values, i64 %i
    store i16 %value_i16, ptr %value_ptr
    ret void
}
