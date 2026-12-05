from itertools import product
from functools import reduce
from string import digits
from math import floor 

foldl = lambda func, acc, xs: reduce(func, xs, acc)

INSTRS = "[9] [0->2] [1->9] [*7] [bksp] [/2] [*8] [4] [oct]".split(" ")

def preform_instr(val: str, instr: str) -> str:
    if val == "": val = "0"
    
    if instr == "[oct]":
        return oct(int(val))[2:]
    
    if instr == "[bksp]":
        return val[:-1]
        
    if instr[1] == "*":
            return str(int(val) * int(instr[2]))
        
    if instr[1] == "/":
        return str(floor(int(val) / int(instr[2]))) 
    
    if len(instr) == 3 :
        return val + instr[1]
    
    return val.replace(instr[1], instr[4])
    

def part1():
    perms = [perm for i in range(4) for perm in product(INSTRS, repeat=i)]
    results = [foldl(preform_instr, "0", perm) for perm in perms]
    return (sum(set(map(lambda x: int(x) if x != "" else 0, results))))

def part2():
    seen = {0}
    to_visit = {"0"}
    while to_visit:
        val = to_visit.pop()
        for instr in INSTRS:
            new_val = int(x) if (x := preform_instr(val, instr)) != "" else 0
            if new_val not in seen and new_val != "" and 0 <= int(new_val) <= 9999:
                seen.add(new_val)
                to_visit.add(str(new_val))
    return sum(map(int, seen))

print("Part 1:", part1())
print("Part 2:", part2())