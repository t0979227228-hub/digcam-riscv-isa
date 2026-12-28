# Reads the dot2 test results from the board through the USB-Blaster.
# Usage: quartus_stp -t read_result.tcl
catch {package require ::quartus::insystem_source_probe}

# Prints a line and keeps it for result.txt.
set lines {}
proc say {text} { puts $text; lappend ::lines $text }

proc word {hex index} {
    # word 0 is the least significant 32 bits
    set last [expr {[string length $hex] - 1 - 8 * $index}]
    return [string range $hex [expr {$last - 7}] $last]
}
proc unsigned32 {h} { scan $h %x v; return [expr {$v & 0xffffffff}] }
proc signed32 {h} {
    set v [unsigned32 $h]
    if {$v >= 0x80000000} { set v [expr {$v - 0x100000000}] }
    return $v
}

proc ratio {a b} {
    if {$b == 0} { return "n/a" }
    return [format "%.2f" [expr {double($a) / $b}]]
}

proc report {hex timer_hex} {
    set bits [unsigned32 [word $hex 8]]
    set runs [unsigned32 [word $hex 0]]
    say "===== T-Core PicoRV32 + dot2 : results read from the board ====="
    if {$runs == 0} {
        say "The test has not finished yet. Run read_result.bat in a few seconds."
        return
    }
    foreach {name index} {repeat 0 timer_plain 1 timer_dot2 2 cycle_plain 3 cycle_dot2 4 instret_plain 5 instret_dot2 6 same 7} {
        set $name [unsigned32 [word $timer_hex $index]]
    }
    set pass [expr {[unsigned32 [word $hex 7]] == 1 && $same == 1 && ($bits & 3) == 1}]
    say "finished test runs : $runs"
    say "dot2 test          : [signed32 [word $hex 1]] [signed32 [word $hex 2]]   (expected 28 -28)"
    say "dot8 plain / dot2  : [signed32 [word $hex 3]] / [signed32 [word $hex 4]]   (expected -720 / -720)"
    say "cycles for 100 dot8: plain=[unsigned32 [word $hex 5]] dot2=[unsigned32 [word $hex 6]]"
    say ""
    say "Timer comparison, $repeat x dot8"
    say [format "%-22s %14s %14s %8s" "" "without dot2" "with dot2" "ratio"]
    say [format "%-22s %14u %14u %8s" "timer (us)" $timer_plain $timer_dot2 [ratio $timer_plain $timer_dot2]]
    say [format "%-22s %14u %14u %8s" "cycle" $cycle_plain $cycle_dot2 [ratio $cycle_plain $cycle_dot2]]
    say [format "%-22s %14u %14u %8s" "retired instructions" $instret_plain $instret_dot2 [ratio $instret_plain $instret_dot2]]
    say ""
    say "result             : [expr {$pass ? "PASS" : "FAIL"}]"
    say "================================================================"
}

proc main {} {
    foreach cable [get_hardware_names] {
        if {[catch {get_device_names -hardware_name $cable} devices]} { continue }
        foreach device $devices {
            if {![string match "*10M50*" $device]} { continue }
            start_insystem_source_probe -hardware_name $cable -device_name $device
            # The first byte tells the two probes apart: D2 = dot2 results, 71 = timer results.
            foreach index {0 1} {
                if {[catch {read_probe_data -instance_index $index -value_in_hex} data]} {
                    set problem $data
                    continue
                }
                set data [string toupper [string range "[string repeat 0 72]$data" end-71 end]]
                set probe([string range $data 0 1]) $data
            }
            end_insystem_source_probe
            if {[info exists probe(D2)] && [info exists probe(71)]} {
                report $probe(D2) $probe(71)
            } elseif {[info exists problem]} {
                say "ERROR: $problem"
            } else {
                say "ERROR: this board is not running the timer version. Run run_all.bat first."
            }
            return
        }
    }
    say "ERROR: no MAX 10 found. Check the USB cable, SW2 (SW2.1=0, SW2.2=1) and that the VM has not taken the Altera USB device."
}
if {[catch main message]} { say "ERROR: $message" }
set file [open result.txt w]
puts $file [join $lines "\n"]
close $file
