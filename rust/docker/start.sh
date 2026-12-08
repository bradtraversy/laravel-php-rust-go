#!/bin/sh
set -e

./chirper migrate --force
exec ./chirper
