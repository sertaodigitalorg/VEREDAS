.PHONY: up-all down-all restart-all status-all logs-all core edge pwa up-pwa down-pwa status-pwa logs-pwa validate-governance test-deploy test-deploy-contract test-deploy-integration

validate-governance:
	python3 scripts/validate-governance-docs.py

up-all:
	$(MAKE) -C VEREDAS-Core up-all
	$(MAKE) -C VEREDAS-Edge up-all
	$(MAKE) -C VEREDAS-PWA up-all

down-all:
	$(MAKE) -C VEREDAS-PWA down-all
	$(MAKE) -C VEREDAS-Edge down-all
	$(MAKE) -C VEREDAS-Core down-all

restart-all:
	$(MAKE) down-all
	$(MAKE) up-all

status-all:
	$(MAKE) -C VEREDAS-Core status
	$(MAKE) -C VEREDAS-Edge status
	$(MAKE) -C VEREDAS-PWA status

logs-all:
	$(MAKE) -C VEREDAS-Core logs
	$(MAKE) -C VEREDAS-Edge logs
	$(MAKE) -C VEREDAS-PWA logs

core:
	$(MAKE) -C VEREDAS-Core status

edge:
	$(MAKE) -C VEREDAS-Edge status

pwa:
	$(MAKE) -C VEREDAS-PWA status

up-pwa:
	$(MAKE) -C VEREDAS-PWA up-all

down-pwa:
	$(MAKE) -C VEREDAS-PWA down-all

status-pwa:
	$(MAKE) -C VEREDAS-PWA status

logs-pwa:
	$(MAKE) -C VEREDAS-PWA logs

test-deploy: test-deploy-contract test-deploy-integration

test-deploy-contract:
	python3 -m unittest discover -s .github/tests -p 'test_*.py' -v
	bash deploy/core/tests/test-publicar-homologacao.sh
	bash deploy/core/tests/test-backup-frio.sh
	bash deploy/core/tests/test-compose-gateway.sh
	bash deploy/core/tests/test-gateway-homologacao.sh
	bash deploy/core/tests/test-orquestrar-homologacao.sh
	bash deploy/core/tests/test-transicao-gateway-homologacao.sh
	bash deploy/core/tests/test-transicao-gateway-rollback.sh
	bash deploy/core/tests/test-trava-publicacao.sh
	bash deploy/core/tests/test-verificar-migracoes.sh

test-deploy-integration:
	bash deploy/core/tests/test-publicacao-homologacao.sh
