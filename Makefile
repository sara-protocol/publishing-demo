SHELL := /bin/bash
.SHELLFLAGS := -e -o pipefail -c
.ONESHELL:

include config/lang.mk

.PHONY: init-book qa build release clean

init-book:
	@mkdir -p manuscript translation figures config scripts build dist docs
	@echo "✅ Book structure initialized"

qa:
	@if [ "$(SOVEREIGN_LANG)" != "zh" ] && [ "$(SOVEREIGN_LANG)" != "en" ]; then
	  echo "❌ invalid SOVEREIGN_LANG: $(SOVEREIGN_LANG) (must be zh or en)"
	  exit 1
	fi

	@if [ "$(SOVEREIGN_LANG)" = "zh" ]; then
	  test -f manuscript/index.md
	  grep -q '^# ' manuscript/index.md
	  grep -q '^版本：' manuscript/index.md
	else
	  test -f translation/en/index.md
	  grep -q '^# ' translation/en/index.md
	  grep -q '^Version:' translation/en/index.md
	fi

	@if [ "$(SOVEREIGN_LANG)" = "zh" ] && [ -d translation/en ]; then
	  test -f translation/en/index.md
	  test -f translation/en/.meta
	fi

	@mkdir -p figures/export
	@shopt -s nullglob

	@if [ "$(SOVEREIGN_LANG)" = "zh" ]; then
	  TEXT=manuscript/index.md
	else
	  TEXT=translation/en/index.md
	fi; \
	for f in figures/export/*; do \
	  base=$$(basename "$$f"); \
	  name="$${base%.*}"; \
	  id="FIG-$$(echo "$$name" | tr 'a-z' 'A-Z')"; \
	  grep -q "\\[$$id\\]" $$TEXT || { echo "❌ figure $$f not referenced in sovereign text (expected [$$id])"; exit 1; }; \
	done

	@echo "✅ QA passed (sovereign=$(SOVEREIGN_LANG))"

build: qa
	@# Extract version from sovereign text and sanitize it (trim spaces + remove CR)
	@if [ "$(SOVEREIGN_LANG)" = "zh" ]; then
	  ver=$$(grep '^版本：' manuscript/index.md | head -n1 | sed 's/^版本：//' | tr -d '\r' | xargs)
	else
	  ver=$$(grep '^Version:' translation/en/index.md | head -n1 | sed 's/^Version://' | tr -d '\r' | xargs)
	fi; \
	test -n "$$ver" || { echo "❌ cannot extract version"; exit 1; }; \
	rm -rf dist; \
	mkdir -p dist; \
	\
	if [ "$(SOVEREIGN_LANG)" = "zh" ]; then \
	  cp -f manuscript/index.md "dist/publishing-demo-$${ver}.zh.md"; \
	  [ -f translation/en/index.md ] && cp -f translation/en/index.md "dist/publishing-demo-$${ver}.en.md" || true; \
	else \
	  cp -f translation/en/index.md "dist/publishing-demo-$${ver}.en.md"; \
	  [ -f manuscript/index.md ] && cp -f manuscript/index.md "dist/publishing-demo-$${ver}.zh.md" || true; \
	fi; \
	echo "✅ build done (sovereign=$(SOVEREIGN_LANG), version=$${ver})"

release: build
	@echo "✅ release ready (sovereign=$(SOVEREIGN_LANG))"

clean:
	@rm -rf dist
	@echo "✅ cleaned"
