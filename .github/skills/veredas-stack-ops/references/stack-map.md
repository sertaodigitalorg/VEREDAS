# Stack Map

## VEREDAS Core

- path: `VEREDAS-Core` relative to the workspace checkout
- makefile: `VEREDAS-Core/Makefile`
- services: `api`, `admin`, `db`, `redis`, `mqtt`, `pgadmin`
- main ports: `8000`, `4200`, `55432`, `6379`, `1883`, `5050`

## VEREDAS Edge

- path: `VEREDAS-Edge` relative to the workspace checkout
- makefile: `VEREDAS-Edge/Makefile`
- services: `local-api`, `pwa-motorista`, `pwa-monitor`, `edge-admin`, `mqtt`
- main ports: `9080`, `4300`, `4301`, `4302`, `1884`

## VEREDAS PWA

- path: `VEREDAS-PWA` relative to the workspace checkout
- makefile: `VEREDAS-PWA/Makefile`

## Root Workspace

- path: the workspace checkout
- makefile: `Makefile`
- scripts: `scripts/wsl-stacks.ps1`, `scripts/wsl-stacks.sh`