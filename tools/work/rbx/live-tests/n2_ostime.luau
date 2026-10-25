local t = os.time({year=2026, month=10, day=10})
print("os.time date-only ->", t, os.date("!%Y-%m-%d %H:%M:%S", t), "server date", os.date("%Y-%m-%d %H:%M"), os.date("!%Y-%m-%d %H:%M"))
return os.date("!%H", t)
