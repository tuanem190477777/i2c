SHELL := /bin/bash

SEED ?= 20260819
TEST ?= smoke

.PHONY: smoke nack stretch random check clean

smoke:
	bash scripts/run_xrun.sh smoke SEED=$(SEED)

nack:
	bash scripts/run_xrun.sh nack SEED=$(SEED)

stretch:
	bash scripts/run_xrun.sh stretch SEED=$(SEED)

random:
	bash scripts/run_xrun.sh random SEED=$(SEED)

check:
	python3 tests/check_project.py

clean:
	find results -mindepth 1 -maxdepth 1 -type f -delete
