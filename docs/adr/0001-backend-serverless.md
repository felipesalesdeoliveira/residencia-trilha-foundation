# ADR 0001 — Backend serverless da Sprint 6

- **Status:** Aceito
- **Data:** 2026-12-16
- **Decisor:** residente
- **Escopo:** arquitetura da root stack `infrastructure/terraform/stacks/02-backend-stack/`

## Contexto

A Sprint 6 deve reconstruir em Terraform o backend serverless do marketplace,
preservando o contrato funcional introduzido na Sprint 2. O repositório já
contém uma implementação candidata da Stack 02 e um ADR anterior dentro do
próprio diretório da stack. Esta decisão faz uma revisão arquitetural desse
estado; ela não aprova retroativamente o HCL existente e não autoriza
provisionamento.

O roteiro `sprints/sprint-06/passo-a-passo/README.md` é a fonte original dos
requisitos desta sprint, mas fica fora deste checkout técnico. Esta revisão
confronta o roteiro com o contrato descrito em `README.md` e
`backend/README.md`, os três handlers e seus adapters DynamoDB, as políticas em
`infrastructure/terraform/access/`, a organização das stacks `00`, `01` e `02`
e o ADR anterior da Stack 02. Para o Engenheiro DevOps, a versão deste ADR
aprovada explicitamente pelo residente é a fonte vinculante da implementação.
O ADR anterior permanece preservado sem alterações como registro histórico da
implementação.

## Requisitos

1. Manter uma root stack independente em `02-backend-stack`, com um único
   provider AWS em `us-east-1` e sem mover ou compartilhar state com as stacks
   `00` e `01`.
2. Preservar o contrato HTTP da aplicação:

   | Método | Rota | Integração |
   | --- | --- | --- |
   | `GET` | `/products` | catálogo |
   | `POST` | `/products` | catálogo |
   | `PUT` | `/products/{id}` | catálogo |
   | `DELETE` | `/products/{id}` | catálogo |
   | `GET` | `/orders` | pedidos |
   | `POST` | `/orders` | pedidos |
   | `GET` | `/seller/orders` | pedidos |

3. Autorizar as sete operações com Cognito User Pools e ID token no cabeçalho
   `Authorization`; os preflights `OPTIONS` não usam authorizer.
4. Preservar os handlers, formatos de evento, variáveis de ambiente e o modo
   `DATA_SOURCE=dynamodb` do código atual.
5. Manter tabela DynamoDB on-demand com partition key string `pk`, bucket de
   imagens privado, SQS com DLQ e três Lambdas com permissões mínimas.
6. Manter CORS limitado à origem aprovada
   `https://frontend.nonprod.fsocloudconsulting.com` tanto na API quanto no
   bucket autorizado, incluindo headers CORS nas respostas das integrações
   proxy e nas respostas padrão de erro do API Gateway.
7. Referenciar artefatos empacotados fora do Terraform e usar hash do conteúdo;
   Terraform não deve compilar aplicação nem instalar dependências.
8. Produzir logs operacionais das três Lambdas e tracing X-Ray ativo nas
   Lambdas e na API. Access logs e execution logs do API Gateway não fazem
   parte desta sprint. Expor somente os outputs não sensíveis necessários ao
   frontend.
9. Manter retenção de logs e da DLQ em 14 dias e redrive da fila com
   `maxReceiveCount = 5`.
10. Respeitar a permissions boundary `backend-runtime-boundary`, o
    profile dedicado `residencia-backend-mcp` e a conta autorizada, sem
    registrar credenciais ou segredos.

## Escopo

- Cognito user pool e app client público;
- API Gateway REST regional, authorizer, rotas, CORS, deployment e stage
  `prod`;
- Lambdas de catálogo, pedidos e processamento assíncrono;
- DynamoDB, bucket S3 de imagens, SQS e DLQ;
- roles e policies de runtime específicas por função;
- log groups, tracing, event source mapping e permissões de invocação;
- backend remoto e outputs da Stack 02.

## Não objetivos

- alterar código ou contrato em `backend/`;
- alterar as stacks `00` e `01` ou qualquer baseline em
  `infrastructure/catch-up/`;
- migrar ou importar recursos de CloudFormation;
- habilitar o adapter RDS, criar VPC, RDS, Proxy, NAT ou endpoints privados;
- migrar a Lambda de pedidos do runtime .NET 8 nesta sprint;
- habilitar access logs ou execution logs do API Gateway;
- modificar a SPA, o pipeline de deploy ou as políticas administrativas fora
  da Stack 02;
- alterar, substituir ou remover o ADR anterior preservado dentro da Stack 02;
- executar `terraform apply` ou `terraform destroy` por força deste ADR.

## Opções consideradas

### 1. Root module direta e isolada para todo o backend — proposta

Mantém Cognito, API, compute, dados e mensageria em uma única root stack, mas
separa os arquivos por responsabilidade. As dependências ficam visíveis e o
laboratório tem um único plano de backend. O custo é compartilhar o ciclo de
vida de todos esses componentes e produzir um plano maior.

### 2. Incorporar o backend à Stack 01

Rejeitada. Isso mistura os ciclos de vida de frontend e backend, amplia o raio
de impacto e viola a fronteira de state definida no repositório.

### 3. Dividir API, compute e dados em vários states

Adiada. Reduziria o raio de impacto por componente, porém exigiria contratos
entre states, ordenação de deploy e mais operação do que o desafio demanda.

### 4. Reutilizar ou importar a baseline CloudFormation

Rejeitada. O catch-up é uma trilha de entrada independente. Importar seus
recursos criaria acoplamento e risco de duas ferramentas administrarem o mesmo
recurso.

### 5. Definir a API por OpenAPI ou por recursos Terraform explícitos

Propõe-se manter recursos explícitos para tornar métodos, authorizer,
integrações, permissões e preflights verificáveis no laboratório. OpenAPI
reduziria blocos repetidos, mas esconderia parte dessas relações e não deve ser
combinado com recursos individuais para a mesma configuração.

## Decisão proposta

Adotar a opção 1: uma root module direta, independente e exclusivamente
responsável pelo backend serverless. O HCL hoje presente na Stack 02 é tratado
como implementação candidata a ser comparada com esta decisão depois da
aprovação, não como decisão já aceita.

Os nomes físicos permanecem no prefixo `residencia-f06-`, salvo o bucket de
imagens cujo nome é limitado pela policy local. O stage é `prod`. A tabela usa
`PAY_PER_REQUEST`, chave `pk` e point-in-time recovery. Produtos continuam com
`PRODUCT#<id>` e pedidos com `ORDER#<id>`; os scans atuais são preservados por
compatibilidade, apesar da limitação de escala.

As três funções permanecem separadas, em `arm64`, com os handlers existentes.
Catálogo e processadora usam Node.js 24; a função de pedidos mantém .NET 8
nesta sprint. A migração desse runtime exige uma decisão futura e fica fora do
escopo. Cada função tem log group explícito com retenção de 14 dias e X-Ray
ativo. A API usa X-Ray no stage, sem access logs nem execution logs do API
Gateway.

A fila principal usa visibility timeout de 90 segundos para uma Lambda com
timeout de 15 segundos, DLQ com retenção de 14 dias e `maxReceiveCount = 5`.
O event source mapping usa lote de até dez mensagens e
`ReportBatchItemFailures`, compatível com o handler atual.

## Fluxo

```text
SPA
 ├─> Cognito: cadastro, confirmação, login e emissão do ID token
 └─> API Gateway REST / prod + authorizer Cognito
      ├─> Lambda catálogo
      │    ├─> DynamoDB: produtos
      │    └─> S3 privado: URLs pré-assinadas de imagem
      └─> Lambda pedidos
           ├─> DynamoDB: pedido pending
           └─> SQS: OrderCreated
                └─> Lambda processadora
                     └─> DynamoDB TransactWrite:
                         baixa estoque + pedido processed
```

O consumidor reconhece pedido já processado como duplicado e retorna falhas
parciais por mensagem. Permanece uma janela não transacional entre gravar o
pedido `pending` e publicar o evento na SQS.

## Identidade e permissões

O backend remoto, o provider e os comandos devem usar o profile
`residencia-backend-mcp`, restrito à conta e à região autorizadas, sem segundo
`assume_role` no provider. Cada Lambda recebe uma role própria, com trust apenas
para `lambda.amazonaws.com`, path `/residencia/runtime/` e a boundary
`backend-runtime-boundary`. Na adaptação multiconta, esse é o nome efetivo e já
existente, confirmado pelo HCL, pelas policies locais, pelo ADR anterior aceito
e pela AWS; essa adaptação prevalece sobre o nome original indicado pelo
roteiro. A boundary limita o teto, mas não concede acesso.

As policies inline devem conceder somente:

| Função | Permissões |
| --- | --- |
| Catálogo | `GetItem`, `PutItem`, `DeleteItem` e `Scan` na tabela; `GetObject`, `PutObject` e `DeleteObject` no prefixo autorizado do bucket; logs próprios e telemetria X-Ray |
| Pedidos | `GetItem`, `PutItem` e `Scan` na tabela; `SendMessage` na fila principal; logs próprios e telemetria X-Ray |
| Processadora | `GetItem`, `PutItem` e `UpdateItem` na tabela; receber, remover, consultar e alterar visibilidade somente na fila principal; logs próprios e telemetria X-Ray |

A operação `TransactWriteItems` usada pelo código é autorizada pelas ações IAM
aplicáveis às operações internas sobre os itens da transação, neste caso
`PutItem` e `UpdateItem`; não há concessão separada de
`dynamodb:TransactWriteItems` para a Processadora.

As permissões de invocação das Lambdas HTTP devem ser limitadas ao execution ARN
da API, stage, método e rota aplicáveis. Nenhuma role de runtime pode criar ou
administrar infraestrutura. Falhas `AccessDenied` interrompem o fluxo; não se
troca para um profile mais privilegiado como contorno.

## State e fronteiras de responsabilidade

- a Stack 00 mantém seu state local e apenas cria o bucket remoto;
- a Stack 01 mantém sua chave própria e não é alterada;
- a Stack 02 usa exclusivamente
  `residencia-foundation/02-backend-stack.tfstate` no bucket remoto criado pela
  Stack 00, com criptografia e `use_lockfile = true`;
- não há cópia, migração ou reutilização de state, nem leitura via
  `terraform_remote_state` da Stack 01;
- a origem CORS é entrada explícita da Stack 02, evitando acoplamento de state;
- contratos e artefatos vêm de `backend/`, mas a Stack 02 não passa a ser dona
  desse código.

O lockfile nativo do backend protege operações concorrentes. O versionamento do
bucket remoto, responsabilidade da Stack 00, é a base para recuperar uma versão
anterior do state; sua presença deve ser verificada antes de qualquer plano de
deploy.

## Riscos operacionais e mitigação

- **Pedido pendente sem evento:** a gravação DynamoDB e o envio SQS não são
  atômicos. Monitorar pedidos presos em `pending`; outbox é evolução futura.
- **Duplicidade e reentrega:** SQS entrega ao menos uma vez. Preservar
  idempotência, transação DynamoDB e resposta parcial por lote.
- **Esgotamento de estoque concorrente:** a condição da transação evita estoque
  negativo; mensagens que falharem serão repetidas e depois movidas à DLQ.
- **Custo e latência de `Scan`:** aceitável para o laboratório, inadequado para
  volume alto. Não adicionar GSI sem revisar o contrato de dados.
- **Exposição de imagens:** manter bloqueio de acesso público, CORS estrito e
  URLs pré-assinadas com TTL curto.
- **Nome global do bucket:** colisão impede criação. Não escolher outro nome nem
  adotar bucket existente sem nova decisão e ajuste coordenado da policy.
- **Runtime .NET 8:** será mantido nesta sprint para preservar o contrato e o
  artefato da Lambda de pedidos. A migração será tratada fora deste escopo.
- **Raio de impacto de uma stack única:** um plano pode tocar API, dados e
  compute. Revisar ações destrutivas e replacements por recurso.
- **Observabilidade deliberadamente limitada na API:** sem access logs e
  execution logs do API Gateway, a investigação depende dos logs das funções
  e do X-Ray ativo na API e nas Lambdas. Essa limitação foi aceita para a
  sprint.
- **HCL anterior ao ADR:** recursos já descritos em código podem divergir desta
  proposta. Após aprovação, a implementação deve ser revisada por diff e plano;
  o status deste ADR, sozinho, não ratifica o código.

## Critérios verificáveis de aceite

- [ ] O residente aprovou explicitamente este ADR; o status só então pode mudar.
- [ ] Apenas a Stack 02 aparece no escopo do plano de implementação.
- [ ] Conta, role/profile e região foram confirmados antes de `init` e `plan`.
- [ ] Backend usa a chave exclusiva da Stack 02, criptografia e lockfile; não há
      outro state ou `terraform_remote_state` envolvido.
- [ ] `terraform fmt -check -recursive`, `terraform init` e
      `terraform validate` terminam sem erro.
- [ ] O plano revisado não altera stacks `00`/`01`, catch-up ou código em
      `backend/`, não importa recursos e não contém secrets.
- [ ] O plano contém exatamente sete métodos de negócio autenticados e quatro
      preflights sem autenticação, com CORS restrito à origem aprovada.
- [ ] Cognito, API, três Lambdas, três roles, três log groups, DynamoDB, bucket,
      fila, DLQ e event source mapping estão presentes e conectados conforme o
      fluxo.
- [ ] Catálogo e processadora usam Node.js 24, e pedidos permanecem em .NET 8.
- [ ] A API e as três Lambdas usam X-Ray; a API não configura access logs nem
      execution logs.
- [ ] Os três log groups e a DLQ retêm dados por 14 dias, e o redrive usa
      `maxReceiveCount = 5`.
- [ ] A tabela é on-demand, usa apenas `pk` como chave e tem PITR habilitado.
- [ ] O bucket é privado, criptografado e acessado pela aplicação somente por
      URLs pré-assinadas.
- [ ] IAM respeita roles por função, boundary obrigatória e recursos específicos;
      não há policy administrativa nas roles de runtime.
- [ ] A fila respeita a relação de timeout, redrive e falhas parciais do lote.
- [ ] Um teste autenticado comprova catálogo, upload, pedido `pending`, consumo
      SQS, baixa de estoque e transição para `processed`.
- [ ] O plano final foi apresentado ao residente; nenhum `apply` ocorre sem uma
      autorização explícita posterior sobre esse plano.
- [ ] O ADR anterior dentro da Stack 02 permanece inalterado como histórico.

## Recuperação de falha

1. Interromper novas execuções e preservar logs, ID da execução, plano revisado
   e versão corrente do state; nunca apagar manualmente o lock enquanto houver
   uma operação ativa.
2. Se a falha ocorreu antes de qualquer apply, corrigir a causa e gerar novo
   plano. Não houve mutação de infraestrutura.
3. Em apply parcial, consultar o state e a AWS em modo somente leitura, gerar um
   novo plano e classificar cada ação antes de continuar. Não remover recursos
   manualmente para “alinhar” o state.
4. Se o state estiver corrompido ou tiver sido sobrescrito, recuperar a versão
   imediatamente anterior pelo versionamento do bucket da Stack 00, guardar uma
   cópia do state atual para auditoria e validar o state restaurado antes de
   qualquer nova execução. A recuperação exige autorização específica.
5. Para dados DynamoDB, usar point-in-time recovery em uma nova tabela e validar
   os dados antes de qualquer troca; não sobrescrever a tabela ativa durante a
   investigação.
6. Para mensagens, investigar a DLQ e redirecionar somente após corrigir a causa
   e confirmar idempotência. Não reenviar em massa sem estimar impacto no
   estoque.
7. Se uma versão de Lambda causar regressão, republicar o último artefato
   conhecido e verificável pelo pipeline autorizado; depois reconciliar o HCL e
   revisar um novo plano.
8. Destruição, import, remoção de state ou restauração de objetos S3 não são
   ações automáticas de rollback e exigem decisão explícita do residente.

## Hipóteses

- O bucket remoto da Stack 00 está versionado e disponível; isso deve ser
  confirmado operacionalmente antes do deploy.
- Os três ZIPs são gerados e testados antes do plano por um processo externo ao
  Terraform.

## Consequência da aprovação

Se aprovado, este ADR autoriza apenas iniciar uma revisão/implementação da Stack
02 por meio do fluxo definido no repositório. A aprovação não autoriza alterar
políticas externas, aplicar ou destruir infraestrutura. Um plano completo ainda
deve ser apresentado ao residente e receber autorização explícita separada.
