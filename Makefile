# .env 는 make 가 안 읽는다: 계정 폴더 .envrc (direnv)
WORKING_DIR ?=

check-working-dir:
	@test -n "$(WORKING_DIR)" || { echo "WORKING_DIR is not set: run make in an account folder (or pass WORKING_DIR=<dir>)" >&2; exit 1; }

.PHONY: check-working-dir tf-fmt tf-validate tf-test tf-init tf-plan tf-apply tf-lock tf-clean

# catalog/ 는 계정 밖: 루트에서 WORKING_DIR=terraform
tf-fmt: check-working-dir
	terraform fmt -recursive $(WORKING_DIR)
	terragrunt hcl fmt --working-dir $(WORKING_DIR)

tf-validate: check-working-dir
	terraform fmt -check -diff -recursive $(WORKING_DIR)
	terragrunt hcl fmt --check --diff --working-dir $(WORKING_DIR)
	@set -e; export CLOUDFLARE_ACCOUNT_ID=$${CLOUDFLARE_ACCOUNT_ID:-00000000000000000000000000000000}; \
	export HANSAPP_SERVER_IP=$${HANSAPP_SERVER_IP:-192.0.2.1} HANSAPP_PRIVATE_IP=$${HANSAPP_PRIVATE_IP:-192.0.2.2} MEDIFINDER_API_IP=$${MEDIFINDER_API_IP:-192.0.2.3}; \
	terragrunt run --all --non-interactive --working-dir $(WORKING_DIR) -- init -backend=false; \
	terragrunt run --all --non-interactive --no-auto-init --working-dir $(WORKING_DIR) -- validate

# 모듈은 계정 밖: WORKING_DIR=terraform/catalog/modules
tf-test: check-working-dir
	@set -e; for d in $$(find $(WORKING_DIR) -type d -name tests -not -path "*/.terraform/*" -exec dirname {} \; | sort); do \
		echo "== test $$d"; \
		terraform -chdir=$$d init -backend=false -input=false >/dev/null; \
		terraform -chdir=$$d test; \
	done

tf-init: check-working-dir
	terragrunt run --all --non-interactive --working-dir $(WORKING_DIR) -- init -reconfigure -input=false

tf-plan: tf-init
	terragrunt run --all --non-interactive --working-dir $(WORKING_DIR) -- plan

# 승인 후에만. plan 을 보고 대상 폴더를 WORKING_DIR 로 좁혀 실행한다
tf-apply: tf-init
	terragrunt run --all --working-dir $(WORKING_DIR) -- apply

LOCK_PLATFORMS = -platform=linux_amd64 -platform=darwin_arm64 -platform=darwin_amd64
tf-lock: check-working-dir
	@set -e; export CLOUDFLARE_ACCOUNT_ID=$${CLOUDFLARE_ACCOUNT_ID:-00000000000000000000000000000000}; \
	export HANSAPP_SERVER_IP=$${HANSAPP_SERVER_IP:-192.0.2.1} HANSAPP_PRIVATE_IP=$${HANSAPP_PRIVATE_IP:-192.0.2.2} MEDIFINDER_API_IP=$${MEDIFINDER_API_IP:-192.0.2.3}; \
	for d in $$(find $(WORKING_DIR) -name terragrunt.hcl -not -path "*/.terragrunt-cache/*" -exec dirname {} \; | sort); do \
		echo "== $${d#$(WORKING_DIR)/}"; \
		terragrunt run --non-interactive --working-dir $$d -- init -backend=false -upgrade >/dev/null; \
		terragrunt run --non-interactive --no-auto-init --working-dir $$d -- providers lock $(LOCK_PLATFORMS) >/dev/null; \
	done

tf-clean: check-working-dir
	find $(WORKING_DIR) -type d -name .terragrunt-cache -prune -exec rm -rf {} +
	find $(WORKING_DIR) -type d -name .terraform -prune -exec rm -rf {} +
