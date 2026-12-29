#!/usr/bin/env bash
exec python3 "$(dirname "$0")/../../.agents/hooks/session.py" claude SessionStart
