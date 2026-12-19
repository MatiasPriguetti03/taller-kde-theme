#!/usr/bin/env python3
"""
Taller · Clima — Pronóstico actual, por horas y a 5 días usando Open-Meteo (sin API key).
"""
import datetime
import json
import os
import sys
import time
import urllib.parse
import urllib.request

UID = os.getuid()
GEO_CACHE = f"/tmp/taller-clima-geo-{UID}.json"
DATA_CACHE = f"/tmp/taller-clima-data-{UID}.json"

DAYS_ES = ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]

WMO = {
    0: ("Despejado", "weather-clear", "weather-clear-night"),
    1: ("Mayormente despejado", "weather-few-clouds", "weather-few-clouds-night"),
    2: ("Algo nublado", "weather-few-clouds", "weather-few-clouds-night"),
    3: ("Nublado", "weather-clouds", "weather-clouds-night"),
    45: ("Neblina", "weather-fog", "weather-fog"),
    48: ("Niebla con escarcha", "weather-fog", "weather-fog"),
    51: ("Llovizna leve", "weather-showers-scattered", "weather-showers-scattered-night"),
    53: ("Llovizna", "weather-showers-scattered", "weather-showers-scattered-night"),
    55: ("Llovizna intensa", "weather-showers", "weather-showers-night"),
    61: ("Lluvia leve", "weather-showers-scattered", "weather-showers-scattered-night"),
    63: ("Lluvia", "weather-showers", "weather-showers-night"),
    65: ("Lluvia fuerte", "weather-showers", "weather-showers-night"),
    71: ("Nieve leve", "weather-snow-scattered", "weather-snow-scattered-night"),
    73: ("Nieve", "weather-snow", "weather-snow"),
    75: ("Nieve intensa", "weather-snow", "weather-snow"),
    80: ("Chaparrones leves", "weather-showers-scattered", "weather-showers-scattered-night"),
    81: ("Chaparrones", "weather-showers", "weather-showers-night"),
    82: ("Chaparrones fuertes", "weather-showers", "weather-showers-night"),
    95: ("Tormenta", "weather-storm", "weather-storm-night"),
    96: ("Tormenta con granizo", "weather-storm", "weather-storm-night"),
    99: ("Tormenta fuerte", "weather-storm", "weather-storm-night"),
}


def fetch_json(url, timeout=7):
    req = urllib.request.Request(url, headers={"User-Agent": "TallerClima/1.0"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read().decode("utf-8"))


def wmo_info(code, is_day=1):
    desc, day_ic, night_ic = WMO.get(int(code), ("Variable", "weather-clouds", "weather-clouds-night"))
    return desc, (day_ic if is_day else night_ic)


def resolve_location(city_query):
    city_query = (city_query or "").strip()
    cached = None
    if os.path.exists(GEO_CACHE):
        try:
            with open(GEO_CACHE) as f:
                cached = json.load(f)
        except Exception:
            cached = None

    if cached and cached.get("query") == city_query and (time.time() - cached.get("ts", 0)) < 86400:
        return cached

    if city_query:
        q = urllib.parse.quote(city_query)
        url = f"https://geocoding-api.open-meteo.com/v1/search?name={q}&count=1&language=es&format=json"
        res = fetch_json(url)
        items = res.get("results") or []
        if items:
            it = items[0]
            loc = {
                "query": city_query,
                "city": it.get("name") or city_query,
                "lat": float(it["latitude"]),
                "lon": float(it["longitude"]),
                "ts": time.time(),
            }
            with open(GEO_CACHE, "w") as f:
                json.dump(loc, f)
            return loc

    # Auto-detección por IP
    try:
        ip = fetch_json("https://ipapi.co/json/", timeout=5)
        if ip.get("latitude") is not None and ip.get("longitude") is not None:
            loc = {
                "query": city_query,
                "city": ip.get("city") or "Mi ubicación",
                "lat": float(ip["latitude"]),
                "lon": float(ip["longitude"]),
                "ts": time.time(),
            }
            with open(GEO_CACHE, "w") as f:
                json.dump(loc, f)
            return loc
    except Exception:
        pass

    if cached:
        return cached
    return {"query": city_query, "city": "Montevideo", "lat": -34.9033, "lon": -56.1882, "ts": time.time()}


def main():
    city_query = sys.argv[1] if len(sys.argv) > 1 else ""
    try:
        loc = resolve_location(city_query)
        url = (
            "https://api.open-meteo.com/v1/forecast"
            f"?latitude={loc['lat']}&longitude={loc['lon']}"
            "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m,is_day"
            "&hourly=temperature_2m,precipitation_probability,weather_code,is_day"
            "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max"
            "&timezone=auto&forecast_days=6"
        )
        raw = fetch_json(url)
        cur = raw["current"]
        desc, icon = wmo_info(cur["weather_code"], cur.get("is_day", 1))

        # Próximas 6 franjas cada 2 horas
        now_iso = cur.get("time", "")
        h_times = raw["hourly"]["time"]
        start_idx = 0
        for idx, t in enumerate(h_times):
            if t >= now_iso:
                start_idx = idx + 1
                break
        hourly = []
        for i in range(start_idx, min(start_idx + 12, len(h_times)), 2):
            _, h_icon = wmo_info(raw["hourly"]["weather_code"][i], raw["hourly"]["is_day"][i])
            hourly.append({
                "hour": h_times[i][11:16],
                "temp": round(raw["hourly"]["temperature_2m"][i]),
                "rain": int(raw["hourly"]["precipitation_probability"][i] or 0),
                "icon": h_icon,
            })

        # Próximos 5 días
        d_times = raw["daily"]["time"]
        daily = []
        mins = [raw["daily"]["temperature_2m_min"][i] for i in range(min(5, len(d_times)))]
        maxs = [raw["daily"]["temperature_2m_max"][i] for i in range(min(5, len(d_times)))]
        week_min = min(mins) if mins else 0
        week_max = max(maxs) if maxs else 30

        for i in range(min(5, len(d_times))):
            dt = datetime.date.fromisoformat(d_times[i])
            label = "Hoy" if i == 0 else DAYS_ES[dt.weekday()]
            d_desc, d_icon = wmo_info(raw["daily"]["weather_code"][i], 1)
            daily.append({
                "day": label,
                "desc": d_desc,
                "icon": d_icon,
                "min": round(raw["daily"]["temperature_2m_min"][i]),
                "max": round(raw["daily"]["temperature_2m_max"][i]),
                "rain": int(raw["daily"]["precipitation_probability_max"][i] or 0),
            })

        out = {
            "city": loc["city"],
            "temp": round(cur["temperature_2m"]),
            "feels": round(cur["apparent_temperature"]),
            "humidity": int(cur["relative_humidity_2m"]),
            "wind": round(cur["wind_speed_10m"]),
            "desc": desc,
            "icon": icon,
            "hourly": hourly,
            "daily": daily,
            "weekMin": round(week_min),
            "weekMax": round(week_max),
            "updated": datetime.datetime.now().strftime("%H:%M"),
        }
        with open(DATA_CACHE, "w") as f:
            json.dump(out, f)
        print(json.dumps(out))
    except Exception as e:
        if os.path.exists(DATA_CACHE):
            with open(DATA_CACHE) as f:
                print(f.read())
        else:
            print(json.dumps({"error": str(e)}))


if __name__ == "__main__":
    main()
