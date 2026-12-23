namespace eval smooth_scroll {

set_help_text smooth_all \
{Enable all smooth movement routines, or disable all when they were enabled.
See also the settings smooth_background, smooth_tiles and smooth_sprites.}

proc report {} {
	set texts {}
	foreach {name var} {FONDO smooth_background TILES smooth_tiles SPRITES smooth_sprites} {
		lappend texts "$name: [expr {[set ::$var] ? {SI} : {no}}]"
	}
	message "Suave -> [join $texts {   }]"
}

proc smooth_all {} {
	set new [expr {!($::smooth_background && $::smooth_tiles && $::smooth_sprites)}]
	foreach var {smooth_background smooth_tiles smooth_sprites} { set ::$var $new }
	report
}

proc smooth_toggle {part} {
	set var ::smooth_$part
	set $var [expr {![set $var]}]
	report
}

# Forget everything that was detected and start again.
proc smooth_resync {} {
	set old [list $::smooth_background $::smooth_tiles $::smooth_sprites]
	foreach var {smooth_background smooth_tiles smooth_sprites} { set ::$var false }
	after time 0.05 [namespace code [list restore $old]]
}
proc restore {old} {
	lassign $old ::smooth_background ::smooth_tiles ::smooth_sprites
	message "Suave -> resincronizado"
}

namespace export smooth_all smooth_toggle smooth_resync

} ;# namespace smooth_scroll

namespace import smooth_scroll::*
