{ writers, python3Packages }:

writers.writePython3Bin "gcal-events" {
	libraries = with python3Packages; [ icalendar recurring-ical-events ];
	flakeIgnore = [ "E501" "E302" "E305" "W191" "E101" ];
} (builtins.readFile ./gcal-events.py)
