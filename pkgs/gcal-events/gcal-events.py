import json
import os
import sys
import time
import urllib.request
from datetime import date, datetime, timedelta

import icalendar
import recurring_ical_events


def fail(msg):
	print(json.dumps({"error": msg}))
	sys.exit(0)


url_file, start, end = sys.argv[1:4]

try:
	url = open(os.path.expanduser(url_file)).read().strip()
except OSError:
	fail("no link")

if not url:
	fail("no link")

cache_dir = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "quickshell")
cache = os.path.join(cache_dir, "calendar.ics")
os.makedirs(cache_dir, exist_ok=True)

if not os.path.exists(cache) or time.time() - os.path.getmtime(cache) > 300:
	try:
		with urllib.request.urlopen(url, timeout=20) as r:
			data = r.read()
		with open(cache, "wb") as f:
			f.write(data)
	except Exception:
		if not os.path.exists(cache):
			fail("fetch failed")

try:
	with open(cache, "rb") as f:
		cal = icalendar.Calendar.from_ical(f.read())
except Exception:
	fail("bad calendar")

first = date.fromisoformat(start)
last = date.fromisoformat(end)
events = []

for e in recurring_ical_events.of(cal).between(first, last + timedelta(days=1)):
	s = e.decoded("DTSTART")
	title = str(e.get("SUMMARY", "")) or "(no title)"
	if isinstance(s, datetime):
		s = s.astimezone() if s.tzinfo else s
		end_dt = e.decoded("DTEND", s)
		end_dt = end_dt.astimezone() if isinstance(end_dt, datetime) and end_dt.tzinfo else end_dt
		events.append({
			"date": s.date().isoformat(),
			"start": s.strftime("%H:%M"),
			"end": end_dt.strftime("%H:%M") if isinstance(end_dt, datetime) else "",
			"title": title,
			"allDay": False,
		})
	else:
		stop = e.decoded("DTEND", s + timedelta(days=1))
		day = s
		while day < stop:
			events.append({"date": day.isoformat(), "start": "", "end": "", "title": title, "allDay": True})
			day += timedelta(days=1)

events = [x for x in events if start <= x["date"] <= end]
events.sort(key=lambda x: (x["date"], not x["allDay"], x["start"]))
print(json.dumps(events))
