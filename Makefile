DOCKER             ?= docker
IMAGE              ?= gcc
FILE               ?= Dockerfile.gcc
DEPS_FILE          ?= Dockerfile.deps
VERSIONS           ?= ubuntu18.04 ubuntu22.04
PIP_INDEX_URL      ?= https://mirrors.aliyun.com/pypi/simple
DOCKER_BUILD_FLAGS ?=

# Base image per tag: the image tag keeps the flavor name (gcc:ubuntu18.04)
# while FROM needs the distro tag (ubuntu:18.04). Add a BASE_<version> line
# when adding an entry to VERSIONS.
BASE_ubuntu18.04 := ubuntu:18.04
BASE_ubuntu22.04 := ubuntu:22.04

# Resolve against this Makefile so `make -C` and `make -f ...` work whatever
# the caller's cwd is.
DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))

.PHONY: help all $(VERSIONS) deps $(addprefix deps-,$(VERSIONS))

help:
	@echo 'Usage: make [target] [VAR=value ...]'
	@echo ''
	@echo 'Build gcc images from $(FILE) and refresh their Python packages from'
	@echo 'requirements.txt. The base image is chosen via the `from` build arg;'
	@echo 'user.sh (the uid/gid rewrite layer) is not involved.'
	@echo ''
	@echo 'Targets:'
	@echo '  all          Build $(addprefix $(IMAGE):,$(VERSIONS))'
	@echo '  <version>    Build $(IMAGE):<version>; versions: $(VERSIONS)'
	@echo '  deps         Update $(addprefix $(IMAGE):,$(VERSIONS)) from requirements.txt'
	@echo '  help         Show this message (default)'
	@echo ''
	@echo 'Examples:'
	@echo '  make                         show this message'
	@echo '  make all                     build every image'
	@echo '  make ubuntu18.04             build one image'
	@echo '  make deps                    update requirements in existing images'
	@echo "  make DOCKER_BUILD_FLAGS='--no-cache' all"
	@echo ''
	@echo 'Variables:'
	@echo '  DOCKER              container CLI            [$(DOCKER)]'
	@echo '  IMAGE               image repository         [$(IMAGE)]'
	@echo '  FILE                Dockerfile               [$(FILE)]'
	@echo '  DEPS_FILE           deps Dockerfile          [$(DEPS_FILE)]'
	@echo '  VERSIONS            tags built by "all"      [$(VERSIONS)]'
	@echo '  PIP_INDEX_URL       pip index for deps       [$(PIP_INDEX_URL)]'
	@echo '  DOCKER_BUILD_FLAGS  extra docker build flags [$(DOCKER_BUILD_FLAGS)]'

all: $(VERSIONS)

$(VERSIONS):
	@if [ -z '$(BASE_$@)' ]; then \
		echo "No base image defined for $@; add BASE_$@ := <image>" >&2; \
		exit 1; \
	fi
	$(DOCKER) build $(DOCKER_BUILD_FLAGS) \
		--build-arg from=$(BASE_$@) \
		-t $(IMAGE):$@ \
		-f $(DIR)/$(FILE) \
		$(DIR)

deps: $(addprefix deps-,$(VERSIONS))

# Static pattern rule (not an implicit one): the targets are declared .PHONY
# above, and make skips implicit-rule search for phony targets.
$(addprefix deps-,$(VERSIONS)): deps-%:
	$(DOCKER) build $(DOCKER_BUILD_FLAGS) \
		--build-arg from=$(IMAGE):$* \
		--build-arg pip_index_url=$(PIP_INDEX_URL) \
		-t $(IMAGE):$* \
		-f $(DIR)/$(DEPS_FILE) \
		$(DIR)
