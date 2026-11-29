"""Deployment-configurable local time zone for reports and UI timestamps."""

import os
from zoneinfo import ZoneInfo


LOCAL_TZ = ZoneInfo(os.environ.get("TZ", "UTC"))
