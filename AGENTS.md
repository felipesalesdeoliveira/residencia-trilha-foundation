# AGENTS.md — Residência, Trilha Foundation

Instruções do repositório técnico `residencia-trilha-foundation`. Este arquivo cobre arquitetura, código, Terraform, agentes e skills deste repositório (regras pessoais de entregas e LinkedIn ficam fora deste repo).

## Estrutura do repositório

- `site/`: SPA React + TypeScript.
- `backend/`: Lambdas do marketplace (`01-catalog-backend-api-lambda`, `02-order-backend-api-lambda`, `03-order-processor-lambda`), contratos, SQL e testes.
- `infrastructure/catch-up/`: baselines CloudFormation para entrada em sprints anteriores. **Não alterar** durante implementações Terraform.
- `infrastructure/terraform/stacks/`: root stacks Terraform independentes:
  - `00-remote-backend-stack/` — bucket de state (state local, fora do Git).
  - `01-frontend-stack/` — frontend, CloudFront, ACM e Route 53 (chave `residencia-foundation/01-frontend-stack.tfstate`).
  - `02-backend-stack/` — backend serverless da Sprint 6 (chave `residencia-foundation/02-backend-stack.tfstate`).
- `infrastructure/terraform/access/`: políticas e boundaries IAM do laboratório.

## Fronteiras de state e isolamento

- Cada root stack possui ciclo de vida e state independentes, com provider único AWS em `us-east-1` e `use_lockfile = true` nos backends remotos.
- Nunca migre state entre stacks nem reutilize a chave de outra stack.
- Na Sprint 6, trabalhe apenas em `infrastructure/terraform/stacks/02-backend-stack/` e preserve `00-remote-backend-stack`, `01-frontend-stack`, `infrastructure/catch-up/` e os contratos da API em `backend/`.

## Fluxo de agentes e skills (Codex)

1. **Desenho e ADR:** use o agente `arquiteto-residencia` (`.codex/agents/arquiteto-residencia.toml`) para analisar requisitos e contratos e redigir o ADR em `docs/adr/0001-backend-serverless.md` com status **Proposto**. **Somente o residente aprova o ADR.**
2. **Implementação Terraform:** somente após confirmação explícita de aprovação do ADR, use o agente `engenheiro-devops-residencia` (`.codex/agents/engenheiro-devops-residencia.toml`) para implementar a stack e validar o HCL.
3. **Planejamento e revisão de deploy:** siga a skill `terraform-deploy` (`.agents/skills/terraform-deploy/SKILL.md`) para confirmar conta/região, rodar `terraform fmt -check -recursive`, `terraform init`, `terraform validate`, `terraform plan` e apresentar o resumo revisável.
4. **MCPs configurados** (`.codex/config.toml`): `terraform-registry` (consulta de documentação de providers/recursos) e `aws-mcp` (profile SSO direto `fso-nonprod-residenciabackendprovisioner`, `us-east-1`).

## Segurança, validação e Git

- Nunca execute `terraform apply` nem `terraform destroy` sem autorização explícita do residente sobre o plano revisado.
- Nunca registre segredos, credenciais ou tokens em saídas, logs ou arquivos.
- Nunca versione `*.tfstate*`, planos binários, `.terraform/` ou arquivos `.env` locais; versione os `.tf` e o `.terraform.lock.hcl`.
- Não execute `git commit` nem `git push` sem pedido explícito.
