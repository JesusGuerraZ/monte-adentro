#!/usr/bin/perl
# Lanza Godot y lo termina al primer error de script o al pasar 55 s: perl tests/gd.pl <args de godot>
$|=1; my $pid=open(my $f,"-|","exec godot @{[map{quotemeta}@ARGV]} 2>&1") or die;
my $bad=0;
$SIG{ALRM}=sub{ if(!$bad){print "TIEMPO AGOTADO\n"} kill 'KILL',$pid; exit 1 }; alarm 55;
while(<$f>){ next if /^\s*$|^Godot Engine|^Metal/; print; if(/SCRIPT ERROR|SHADER ERROR/ && !$bad){$bad=1; alarm 1} }
close $f; exit($bad);
