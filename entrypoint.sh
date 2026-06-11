#!/bin/sh
set -eu

# Start the Spring Boot application as PID 1 so container signals are handled correctly.
exec java -jar /app/toxictypoapp.jar "$@"
