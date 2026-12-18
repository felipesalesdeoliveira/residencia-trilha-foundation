# ADR 0002 - Acesso direto de provisionamento pelo IAM Identity Center

- **Status:** Aceito
- **Data:** 17/12/2026
- **Escopo:** autenticação local do backend remoto, provider AWS, AWS CLI e AWS MCP na conta NonProd
- **Decisor:** residente

## Contexto

A Sprint 06 foi entregue usando o profile local `residencia-backend-mcp`. Esse profile partia de uma sessão SSO administrativa e assumia a role IAM personalizada `residencia-backend-terraform-nonprod`.

O modelo funcionava e aplicava menor privilégio à sessão assumida, mas mantinha duas configurações locais encadeadas e usava uma identidade administrativa como origem. O IAM Identity Center já centraliza o acesso humano às contas Management, NonProd e Production.

## Opções consideradas

### Manter o encadeamento SSO e role personalizada

Preserva a trust policy personalizada e a role com ARN estável, mas exige `source_profile`, `role_arn` e uma segunda chamada `AssumeRole` em cada sessão local.

### Usar diretamente o profile SSO administrativo

Reduz a configuração local, mas concede a Terraform e MCP permissões administrativas além do escopo da Residência. Opção rejeitada.

### Criar um permission set limitado e um profile SSO direto

Centraliza a autorização no IAM Identity Center, elimina o encadeamento local e mantém as permissões limitadas ao provisionamento do backend na NonProd.

## Decisão

Foi criado o permission set `ResidenciaBackendProvisioner`, atribuído ao residente somente na conta NonProd. Sua inline policy preserva o escopo aprovado para o provisionamento da Sprint 06.

O backend S3, o provider AWS, os comandos locais e o AWS MCP passam a usar o profile SSO direto `fso-nonprod-residenciabackendprovisioner`.

Esse profile referencia a sessão SSO `felipe-sso`, a conta NonProd e o permission set `ResidenciaBackendProvisioner`. Ele não possui `source_profile`, `role_arn` personalizado nem um segundo bloco `assume_role` no Terraform.

As roles de runtime das Lambdas, suas inline policies e a permissions boundary `backend-runtime-boundary` não mudam.

## Consequências

- Terraform e AWS MCP deixam de depender de uma sessão administrativa como origem operacional.
- A autorização de provisionamento passa a ser administrada centralmente pelo IAM Identity Center.
- O acesso continua baseado em credenciais temporárias.
- O profile administrativo permanece separado para atividades excepcionais.
- O permission set provisiona uma role reservada do IAM Identity Center na NonProd.
- O modelo anterior permanece disponível temporariamente como caminho de recuperação até uma decisão separada de retirada.

## Validação

- `sts:GetCallerIdentity` confirmou a role reservada correspondente ao permission set na NonProd.
- `dynamodb:DescribeTable` foi permitido para a tabela da Residência.
- `ec2:DescribeInstances` foi negado por ausência de permissão.
- `terraform init -reconfigure` concluiu usando o mesmo bucket e a mesma chave de state.
- `terraform fmt -check -recursive` e `terraform validate` passaram.
- `terraform plan -detailed-exitcode` retornou `No changes`.
- O AWS MCP foi reiniciado a partir da raiz do repositório e `sts:GetCallerIdentity` confirmou a role reservada `AWSReservedSSO_ResidenciaBackendProvisioner_*`, sem consultar ou alterar recursos.

## Recuperação

Se o acesso SSO direto falhar, recriar temporariamente o profile `residencia-backend-mcp` apontando para a role anterior, restaurá-lo no backend, na variável do provider e na configuração do AWS MCP, executar `terraform init -reconfigure` e confirmar novamente `terraform plan` sem mudanças. A role anterior permanece preservada até uma decisão separada de retirada.
