if {[catch {

    set RUN $::env(PD_RUN)

    set SHOTS $::env(SHOTS)

    set STAGE $::env(STAGE)

    set NAME $::env(IMAGE_NAME)

    puts "===== RESTORING $STAGE ====="

    restoreDesign \
        $RUN/checkpoints/${STAGE}.enc.dat \
        rv32i_core

    deselectAll

    win

    zoomBox 0.0 0.0 210.0 209.95

    if {$NAME eq "05_clock_tree"} {

        set clocks [dbGet top.nets.name CTS_*]

        foreach net [concat clk $clocks] {

            if {$net ne "0x0"} {
                catch {selectNet $net}
            }
        }
    }

    catch {update}

    after 1000

    catch {update}

    puts "===== CAPTURING $NAME ====="

    dumpToGIF $SHOTS/${NAME}.gif

    if {![file exists $SHOTS/${NAME}.gif] ||
        [file size $SHOTS/${NAME}.gif] == 0} {

        error "Image export failed"
    }

    puts "CAPTURE SUCCESS: $NAME"

} err]} {

    puts "CAPTURE FAILED: $err"

    puts $::errorInfo

    exit 1

}

exit
