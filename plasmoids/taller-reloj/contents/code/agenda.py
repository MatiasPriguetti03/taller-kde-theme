#!/usr/bin/env python3
"""Lee un calendario iCal (p. ej. la dirección secreta de Google Calendar) y devuelve
en JSON los eventos de los próximos N días, expandiendo las repeticiones comunes."""
import sys, json, urllib.request, datetime as dt
from zoneinfo import ZoneInfo

LOCAL = dt.datetime.now().astimezone().tzinfo
WEEKDAYS = {"MO": 0, "TU": 1, "WE": 2, "TH": 3, "FR": 4, "SA": 5, "SU": 6}


def unescape(v):
    return v.replace("\\n", " ").replace("\\,", ",").replace("\\;", ";").replace("\\\\", "\\")


def parse_dt(v, p):
    v = v.strip()
    if p.get("VALUE") == "DATE" or len(v) == 8:
        d = dt.datetime.strptime(v[:8], "%Y%m%d")
        return d.replace(tzinfo=LOCAL), True
    if v.endswith("Z"):
        return dt.datetime.strptime(v, "%Y%m%dT%H%M%SZ").replace(tzinfo=dt.timezone.utc), False
    d = dt.datetime.strptime(v[:15], "%Y%m%dT%H%M%S")
    tz = LOCAL
    if "TZID" in p:
        try:
            tz = ZoneInfo(p["TZID"].strip('"'))
        except Exception:
            pass
    return d.replace(tzinfo=tz), False


def add_months(d, n):
    m = d.month - 1 + n
    y, m = d.year + m // 12, m % 12 + 1
    try:
        return d.replace(year=y, month=m)
    except ValueError:
        return None  # p. ej. 31 en un mes de 30 días


def occurrences(ev, win_start, win_end):
    start, rr = ev["start"], ev.get("rrule")
    if not rr:
        yield start
        return
    freq = rr.get("FREQ", "")
    interval = int(rr.get("INTERVAL", "1") or 1)
    count = int(rr["COUNT"]) if "COUNT" in rr else None
    until = None
    if "UNTIL" in rr:
        until = parse_dt(rr["UNTIL"], {})[0]
    byday = [WEEKDAYS[x[-2:]] for x in rr.get("BYDAY", "").split(",") if x[-2:] in WEEKDAYS]
    n = 0
    for step in range(3000):
        if freq == "DAILY":
            cands = [start + dt.timedelta(days=step * interval)]
        elif freq == "WEEKLY":
            week0 = start - dt.timedelta(days=start.weekday())
            wk = week0 + dt.timedelta(weeks=step * interval)
            days = sorted(byday) if byday else [start.weekday()]
            cands = [wk + dt.timedelta(days=d) for d in days]
        elif freq == "MONTHLY":
            cands = [add_months(start, step * interval)]
        elif freq == "YEARLY":
            cands = [add_months(start, step * 12 * interval)]
        else:
            yield start
            return
        for c in cands:
            if c is None or c < start:
                continue
            if until and c > until:
                return
            n += 1
            if count and n > count:
                return
            yield c
        if cands and cands[0] is not None and cands[0] > win_end:
            return


def main():
    url, days = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 7
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    raw = urllib.request.urlopen(req, timeout=20).read().decode("utf-8", "replace")

    lines = []
    for l in raw.splitlines():
        if l[:1] in (" ", "\t") and lines:
            lines[-1] += l[1:]
        else:
            lines.append(l)

    events, cur = [], None
    for l in lines:
        if l == "BEGIN:VEVENT":
            cur = {"exdate": set()}
        elif l == "END:VEVENT" and cur is not None:
            if "start" in cur:
                events.append(cur)
            cur = None
        elif cur is not None and ":" in l:
            k, v = l.split(":", 1)
            name, *params = k.split(";")
            p = dict(x.split("=", 1) for x in params if "=" in x)
            if name == "DTSTART":
                cur["start"], cur["allDay"] = parse_dt(v, p)
            elif name == "DTEND":
                cur["end"] = parse_dt(v, p)[0]
            elif name == "SUMMARY":
                cur["title"] = unescape(v)
            elif name == "LOCATION":
                cur["location"] = unescape(v)
            elif name == "RRULE":
                cur["rrule"] = dict(x.split("=", 1) for x in v.split(";") if "=" in x)
            elif name == "EXDATE":
                for x in v.split(","):
                    cur["exdate"].add(parse_dt(x, p)[0])
            elif name == "RECURRENCE-ID":
                cur["recid"] = parse_dt(v, p)[0]
            elif name == "UID":
                cur["uid"] = v
            elif name == "STATUS":
                cur["status"] = v

    overridden = {(e.get("uid"), e["recid"]) for e in events if "recid" in e}
    now = dt.datetime.now(LOCAL)
    win_start = now.replace(hour=0, minute=0, second=0, microsecond=0)
    win_end = win_start + dt.timedelta(days=days)

    out = []
    for e in events:
        if e.get("status") == "CANCELLED":
            continue
        dur = (e["end"] - e["start"]) if "end" in e else dt.timedelta(days=1 if e["allDay"] else 0, hours=0 if e["allDay"] else 1)
        for s in occurrences(e, win_start, win_end):
            if s > win_end:
                break
            if s in e["exdate"] or ("recid" not in e and (e.get("uid"), s) in overridden):
                continue
            end = s + dur
            if end <= win_start:
                continue
            out.append({
                "title": e.get("title", "(sin título)"),
                "location": e.get("location", ""),
                "start": int(s.timestamp() * 1000),
                "end": int(end.timestamp() * 1000),
                "allDay": e["allDay"],
            })
    out.sort(key=lambda x: (x["start"], not x["allDay"]))
    print(json.dumps(out[:60], ensure_ascii=False))


if __name__ == "__main__":
    try:
        main()
    except Exception as ex:
        print(json.dumps({"error": str(ex)}))
