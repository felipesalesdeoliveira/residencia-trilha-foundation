# ADR-001 — Layout do backend serverless da Sprint 2

- Status: Aceito
- Data: 2026-12-14
- Data da decisão: 2026-12-14
- Emenda aprovada: 2026-12-14 — logs explícitos somente nas Lambdas; API Gateway com X-Ray ativo, sem access/execution logs
- Escopo: `infrastructure/terraform/stacks/02-backend-stack`

## Contexto

A Sprint 2 entrega um marketplace serverless composto por uma SPA autenticada,
uma API Gateway REST, três funções Lambda, uma tabela DynamoDB, um bucket S3 de
imagens e uma fila SQS com dead-letter queue. A aplicação já define o contrato
HTTP e os handlers; esta decisão trata somente da reconstrução da infraestrutura
em uma root stack Terraform independente.

O fluxo funcional que deve ser preservado é:

1. A SPA autentica o usuário no Cognito e envia o ID token no cabeçalho
   `Authorization`.
2. A API Gateway valida o token com um authorizer do tipo Cognito user pools.
3. A Lambda de catálogo consulta e altera produtos no DynamoDB e emite URLs
   pré-assinadas para upload e leitura das imagens no bucket autorizado.
4. A Lambda de pedidos consulta o produto, grava o pedido com status `pending`
   e publica um evento `OrderCreated` na fila.
5. A Lambda processadora consome a fila e executa uma transação no DynamoDB que
   reduz o estoque e muda o pedido para `processed`.
6. Falhas parciais do lote SQS retornam somente os identificadores das mensagens
   que devem ser repetidas; mensagens que excederem as tentativas seguem para a
   dead-letter queue.

A stack deve ser isolada das stacks `00-remote-backend-stack` e
`01-frontend-stack`. A stack 00 fornece apenas o bucket já existente para o state
remoto. Nenhum recurso, state ou endereço Terraform da stack 01 será importado,
migrado, reutilizado ou alterado.

Referências principais:

- [Terraform Best Practices — Code structure](https://www.terraform-best-practices.com/code-structure)
- [Terraform Best Practices — Naming conventions](https://www.terraform-best-practices.com/naming)
- [Terraform Registry — AWS provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [AWS — Cognito user pool authorizer para REST APIs](https://docs.aws.amazon.com/apigateway/latest/developerguide/apigateway-integrate-with-cognito.html)
- [AWS — Configuração de Lambda com SQS](https://docs.aws.amazon.com/lambda/latest/dg/services-sqs-configure.html)
- [AWS — Execution role da Lambda](https://docs.aws.amazon.com/lambda/latest/dg/lambda-intro-execution-role.html)
- [AWS Service Authorization Reference — Amazon Cognito User Pools](https://docs.aws.amazon.com/service-authorization/latest/reference/list_cognito-idp.html)

## Contrato da API e restrições

### Operações de negócio

| Operação | Método e rota | Autenticação | Integração | Resultado principal |
| --- | --- | --- | --- | --- |
| Listar produtos | `GET /products` | Cognito | Lambda de catálogo | Produtos e URLs temporárias de leitura |
| Cadastrar produto | `POST /products` | Cognito | Lambda de catálogo | Produto e URLs temporárias de upload |
| Atualizar produto | `PUT /products/{id}` | Cognito | Lambda de catálogo | Produto atualizado e eventuais URLs de upload |
| Remover produto | `DELETE /products/{id}` | Cognito | Lambda de catálogo | Confirmação da remoção e exclusão das imagens |
| Listar compras | `GET /orders` | Cognito | Lambda de pedidos | Pedidos cujo comprador é o `sub` autenticado |
| Criar pedido | `POST /orders` | Cognito | Lambda de pedidos | Pedido `pending` e evento publicado na SQS |
| Listar vendas | `GET /seller/orders` | Cognito | Lambda de pedidos | Pedidos cujo vendedor é o `sub` autenticado |

As sete operações usarão integração Lambda proxy. Os quatro recursos finais
expostos (`/products`, `/products/{id}`, `/orders` e `/seller/orders`) terão
preflight `OPTIONS` próprio, integração mock e autorização `NONE`. O preflight
aceitará somente a origem
`https://frontend.nonprod.fsocloudconsulting.com`, os cabeçalhos `Content-Type`
e `Authorization` e os métodos pertinentes ao recurso. As respostas das duas
Lambdas HTTP já devolvem `Access-Control-Allow-*`; a variável `ALLOWED_ORIGIN`
usará exatamente essa mesma origem. Respostas padrão 4xx e 5xx da API também
devem receber o cabeçalho de origem para que erros de autenticação não sejam
mascarados pelo navegador como falhas de CORS.

O authorizer será `COGNITO_USER_POOLS`, com token obtido do cabeçalho
`Authorization`. Como a Sprint 2 não possui resource server nem scopes
customizados, será preservado o uso do ID token e dos claims `sub`, `email`,
`name` e `given_name`. O app client não terá client secret e manterá os fluxos
SRP e refresh usados pela SPA.

Restrições obrigatórias:

- Região `us-east-1` e uma única configuração do provider AWS.
- Profile `residencia-backend-mcp` no backend, provider e comandos CLI.
- O profile já assume a role de provisionamento; não haverá outro
  `assume_role` no provider nem no backend.
- `allowed_account_ids` será preenchido com a conta obtida da identidade atual,
  sem registrar esse valor neste ADR ou em documentação pública.
- Funções, tabela e filas usarão o prefixo físico `residencia-f06-`.
- Roles Lambda usarão o path `/residencia/runtime/`, nomes `residencia-f06-*` e
  a permissions boundary `backend-runtime-boundary`.
- O ARN da boundary será montado na implementação com a conta da identidade
  atual e o nome confirmado da policy; ele não será reproduzido neste ADR.
- Somente o bucket de imagens autorizado pelo documento
  `infrastructure/terraform/access/backend-permissions-policy.json` será criado
  e usado. O nome não será generalizado nem substituído.
- Não haverá criação auxiliar de recursos por AWS MCP.

### Correção IAM concluída antes da implementação

A revisão identificou um bloqueio IAM na criação do Cognito. A correção mínima
foi aplicada pelo administrador, validada pelo IAM Access Analyzer e conferida
contra o documento publicado antes de qualquer escrita de HCL ou comando
Terraform.

#### A permissão de criação do Cognito usava um recurso incompatível

`backend-permissions-policy.json` agrupava `cognito-idp:CreateUserPool` com ações
que aceitam o resource type `userpool`. A AWS Service Authorization Reference
não define resource type aplicável para `CreateUserPool`; por isso, essa ação
precisa usar `Resource "*"` e não funciona corretamente quando limitada ao
padrão de user pool usado no statement atual.

O administrador separou somente
`cognito-idp:CreateUserPool` em um statement próprio com `Resource "*"`. Esse
statement foi limitado por `aws:RequestTag` e `aws:TagKeys`, exigindo as
tags obrigatórias do laboratório (`Project`, `ManagedBy` e `Owner`) e seus
valores aprovados. As demais ações Cognito deverão permanecer no statement
restrito aos user pools da conta e região autorizadas. Nenhuma outra permissão
foi ampliada. O documento local e a inline policy publicada ficaram idênticos e
ambos os documentos IAM passaram no Access Analyzer sem findings.

## Alternativas consideradas

### 1. Root stack independente, com arquivos separados por responsabilidade

Alternativa escolhida. Mantém um state exclusivo, reduz o raio de impacto e
segue a organização já adotada pela stack 01, com arquivos pequenos agrupados
por serviço ou responsabilidade. As dependências continuam explícitas no grafo
da mesma root module.

### 2. Acrescentar o backend à stack 01

Rejeitada. Misturaria ciclos de vida, ampliaria o plano e o raio de impacto da
camada frontend e contrariaria a exigência de não alterar stacks anteriores.
Também acoplaria recursos de aplicação a um state que não deve ser reutilizado.

### 3. Reutilizar, importar ou migrar recursos/state do catch-up ou da stack 01

Rejeitada. O catch-up CloudFormation e as root stacks Terraform possuem ciclos
de vida diferentes. Import ou migração introduziria endereços e ownership
ambíguos e violaria a separação solicitada.

### 4. Definir toda a REST API em um documento OpenAPI dentro do Terraform

Não escolhida para a primeira implementação. É uma opção válida para contrato
API-first, porém o provider recomenda não misturar o argumento OpenAPI do REST
API com recursos Terraform individuais de métodos e integrações. Recursos
explícitos deixam authorizer, permissões Lambda, preflights e dependências mais
visíveis para o objetivo didático desta stack. O contrato continuará
centralizado conceitualmente por mapas/locais de rotas, sem duplicar sete blocos
independentes quando uma iteração for segura.

### 5. Usar módulos de Registry para o backend inteiro

Adiada. A composição é pequena o suficiente para uma root module direta, e as
restrições de IAM, nomes, bucket e API são específicas. Um módulo amplo reduziria
visibilidade e poderia pedir permissões ou criar recursos fora do escopo. A
modularização poderá ser reavaliada se outras contas passarem a repetir a mesma
composição.

## Layout proposto e responsabilidade de cada arquivo

Todos os nomes de arquivo serão minúsculos. Identificadores Terraform serão
minúsculos em `snake_case`; hífens ficarão restritos aos nomes físicos exigidos
pela AWS.

```text
02-backend-stack/
├── adr-001-layout-backend-serverless.md  # esta decisão
├── backend.tf                            # backend S3, chave e lockfile
├── versions.tf                           # versões e provider AWS
├── variables.tf                          # entradas, tipos e validações
├── locals.tf                             # nomes físicos, tags e contrato de rotas
├── data.tf                               # identidade/partição/região consultadas
├── cognito.tf                            # user pool e app client
├── dynamodb.tf                           # tabela marketplace e recuperação
├── s3.images.tf                          # bucket privado, CORS e proteção
├── sqs.tf                                # fila, DLQ e redrive policy
├── iam.roles.tf                          # trust, boundary e policies inline por função
├── cloudwatch.logs.tf                    # log groups e retenção
├── lambda.functions.tf                   # três funções e artefatos
├── lambda.events.tf                      # SQS event source e permissões de invocação
├── apigateway.rest.tf                    # REST API, recursos e authorizer
├── apigateway.routes.tf                  # sete métodos e integrações Lambda proxy
├── apigateway.cors.tf                    # quatro preflights e respostas CORS
├── apigateway.deployment.tf              # deployment, stage e redeploy determinístico
└── outputs.tf                            # URL e identificadores operacionais não sensíveis
```

`versions.tf` e `variables.tf` já existem no diretório, mas estão fora de
conformidade com as restrições atuais. Após aprovação, serão corrigidos no mesmo
escopo da stack 02; não serão criadas cópias paralelas.

O layout separa state, configuração do provider, dados, segurança, compute,
eventos e borda HTTP. Não será criado um `main.tf` monolítico. A recomendação de
`main.tf`, `variables.tf`, `outputs.tf` e `versions.tf` da referência é tratada
como base; para esta composição, a divisão lógica adicional facilita leitura e
revisão sem alterar o fato de todos os arquivos formarem uma única root module.

## Recursos e dependências principais

### Identidade e autenticação

- Um Cognito user pool com e-mail como nome de usuário, verificação automática
  de e-mail e política de senha compatível com a Sprint 2.
- Um app client público, sem secret, com SRP, refresh token e prevenção de
  enumeração de usuários.
- Um authorizer Cognito associado aos sete métodos de negócio, nunca aos
  métodos `OPTIONS`.

### Persistência e imagens

- Uma tabela DynamoDB on-demand, com partition key string `pk`, point-in-time
  recovery habilitado e nome iniciado por `residencia-f06-`. O point-in-time
  recovery é uma preservação confirmada da baseline da Sprint 2, não uma decisão
  opcional.
- O modelo atual será preservado: produtos usam chaves `PRODUCT#<id>` e pedidos
  usam `ORDER#<id>`. As listagens continuam com `Scan` e filtros, reconhecendo o
  trade-off de escala da Sprint 2.
- O único bucket de imagens autorizado será privado, com bloqueio de acesso
  público, ownership imposto ao dono do bucket, criptografia e CORS restrito à
  origem `https://frontend.nonprod.fsocloudconsulting.com` para `GET` e `PUT`
  com `Content-Type`.
- A Lambda de catálogo continuará gerando URLs pré-assinadas de upload e leitura;
  o bucket não ganhará leitura pública.

### Mensageria

- Uma fila principal e uma DLQ, ambas com prefixo `residencia-f06-`.
- Visibility timeout de pelo menos seis vezes o timeout da Lambda processadora.
- Redrive para a DLQ com `maxReceiveCount` igual a cinco; isso altera apenas a
  tolerância operacional, não o contrato do evento.
- Event source mapping com lote de até dez mensagens e
  `ReportBatchItemFailures`, compatível com o retorno já implementado no handler.
- O consumidor permanece idempotente: pedido já `processed` é reconhecido como
  duplicado, e estoque/status são atualizados em uma transação.

### Compute e observabilidade

- Lambda de catálogo em Node.js 24, Lambda de pedidos em .NET 8 e Lambda
  processadora em Node.js 24, todas em arm64 para preservar a baseline atual.
- `backend/package.sh` gera os três ZIPs antes do plano. O mesmo script publica a
  Lambda .NET para `linux-arm64`, sem runtime self-contained. Terraform apenas
  referenciará os ZIPs e seus hashes; não executará build, instalação de
  dependências ou empacotamento.
- Variáveis `DATA_SOURCE=dynamodb`, `MARKETPLACE_TABLE_NAME`,
  `PRODUCT_IMAGES_BUCKET`, TTLs das URLs, `ORDER_QUEUE_URL` e `ALLOWED_ORIGIN`
  serão atribuídas somente às funções que delas precisam.
- Logs e tracing ativo da API e das três Lambdas são requisitos da Sprint 06.
  Cada função terá log group explícito com retenção de 14 dias e policy inline
  específica para escrita nos próprios logs. As três roles de runtime terão
  `xray:PutTraceSegments` e `xray:PutTelemetryRecords`; essas ações já estão no
  teto da boundary, mas ainda precisam ser concedidas pelas policies inline.

### API Gateway

- REST API regional e stage `prod`, conforme o contrato da Sprint 06 e a
  baseline da Sprint 2.
- Recursos hierárquicos para `/products`, `/products/{id}`, `/orders`, `/seller`
  e `/seller/orders`.
- Sete métodos autenticados, integrações `AWS_PROXY` e permissões de invocação
  limitadas ao execution ARN da API.
- Quatro métodos `OPTIONS` sem autenticação, com integração mock.
- Deployment dependente do contrato completo e gatilho determinístico de
  redeploy; lifecycle de criação antes da destruição para evitar indisponibilidade
  entre deployments.
- X-Ray ativo no stage `prod`. Não serão configurados access logs nem execution
  logs do API Gateway, pois a conta NonProd não possui a role global de
  CloudWatch Logs e sua criação está fora do escopo IAM desta stack. Os logs
  obrigatórios da sprint serão fornecidos pelas três Lambdas.

## Decisões de state, autenticação e IAM

### State e isolamento

O backend S3 reutilizará o bucket criado pela stack 00 e gravará exclusivamente
na chave `residencia-foundation/02-backend-stack.tfstate`, com criptografia e
`use_lockfile` habilitado. O lock será o objeto adjacente gerenciado pelo próprio
Terraform. Não será usado DynamoDB para locking.

Backend, provider e CLI usarão o profile `residencia-backend-mcp`. Como o profile
já entrega uma sessão da role `residencia-backend-terraform-nonprod`, não haverá
um segundo salto de role. A identidade foi confirmada por chamada read-only do
AWS MCP: a sessão atual está na role esperada e pertence à conta autorizada. O
identificador da conta não é registrado aqui.

Não haverá `terraform_remote_state` para a stack 01. A origem CORS será uma
entrada explícita da stack 02, evitando acesso ao state anterior e permitindo
revisar a origem antes do plano.

### IAM de runtime

Cada função terá uma role própria. Todas terão:

- trust somente para o serviço Lambda;
- path `/residencia/runtime/`;
- nome iniciado por `residencia-f06-`;
- permissions boundary `backend-runtime-boundary`, confirmada nos documentos de
  acesso e na conta atual;
- policy inline própria e específica, sem policy compartilhada ampla.

A boundary define o teto e não concede acesso. As policies inline propostas são:

| Função | DynamoDB | Demais permissões de runtime |
| --- | --- | --- |
| Catálogo | `dynamodb:GetItem`, `dynamodb:PutItem`, `dynamodb:DeleteItem` e `dynamodb:Scan` somente na tabela | `s3:GetObject`, `s3:PutObject` e `s3:DeleteObject` somente nos objetos do bucket autorizado; escrita somente no próprio log group; telemetria mínima do X-Ray |
| Pedidos | `dynamodb:GetItem`, `dynamodb:PutItem` e `dynamodb:Scan` somente na tabela | `sqs:SendMessage` somente na fila principal; escrita somente no próprio log group; telemetria mínima do X-Ray |
| Processadora | `dynamodb:GetItem`, `dynamodb:PutItem` e `dynamodb:UpdateItem` somente na tabela | Consumo, remoção e alteração de visibilidade somente na fila principal; escrita somente no próprio log group; telemetria mínima do X-Ray |

As operações acima correspondem ao código atual. Em particular, a atualização
completa de produto na Lambda de catálogo usa `PutItem`, não `UpdateItem`; a
processadora precisa de `PutItem` e `UpdateItem` dentro de
`TransactWriteItems`. `TransactWriteItems` é uma operação da API, não uma ação
IAM: o DynamoDB autoriza separadamente as ações de cada item da transação. O
código atual usa `PutItem` e `UpdateItem`, sem `ConditionCheckItem` ou
`DeleteItem`. A telemetria mínima significa exatamente
`xray:PutTraceSegments` e `xray:PutTelemetryRecords`.

Nenhuma função receberá ações de criação ou administração de infraestrutura. A
permissions boundary já contém as ações DynamoDB exigidas pelo código atual.

### IAM de provisionamento

A policy local de provisionamento limita a criação às funções, tabelas e filas
com o prefixo exigido, à REST API, ao Cognito, ao bucket de imagens autorizado,
aos log groups definidos e às roles no path autorizado com a boundary correta.
Ela também limita state e lock à chave da stack 02. Antes do primeiro `init` ou
`plan`, a identidade será confirmada novamente e as ações previstas serão
comparadas com essa policy.

Essa revisão identificou e corrigiu a autorização de
`cognito-idp:CreateUserPool`: a ação agora usa um statement próprio com
`Resource "*"`, condicionado às tags obrigatórias do laboratório. As demais
ações Cognito continuam restritas ao user pool. O documento publicado foi
comparado com o arquivo local e não apresentou diferenças.

Se ocorrer `AccessDenied`, a execução será interrompida. O relatório deverá
indicar serviço, operação, tipo de recurso e etapa que falhou, sem credenciais ou
valores sensíveis. Qualquer solicitação ao administrador será limitada à ação e
ao recurso estritamente necessários; não haverá autoalteração de permissões,
troca para profile administrativo nem ampliação da boundary.

## Recomendações confirmadas por cada MCP

### Terraform MCP — provider AWS

- O Registry consultado reportou a linha atual 6.x do provider AWS, compatível
  com a restrição já usada pelo repositório. A versão exata será resolvida e
  registrada no lockfile somente após a aprovação e o `init` autorizado.
- O provider oferece recursos separados para REST API, resources, métodos,
  authorizer, integrações, responses, deployment e stage. A documentação alerta
  para não misturar uma especificação OpenAPI no `body` com esses recursos
  individuais, fundamento para a alternativa escolhida.
- A documentação recomenda publicar a configuração com deployment/stage e usar
  um gatilho de redeploy que represente mudanças nas rotas e integrações, além de
  `create_before_destroy` no deployment.
- O event source mapping suporta SQS, lote configurável e
  `ReportBatchItemFailures`, necessários para preservar o handler atual.
- O execution ARN da REST API deve restringir as permissões que autorizam API
  Gateway a invocar as Lambdas HTTP.

### AWS MCP — identidade e recomendações AWS

- `GetCallerIdentity` confirmou uma sessão da role de backend esperada na conta
  autorizada. Nenhum identificador de conta é publicado neste documento.
- A policy `backend-runtime-boundary` existe na conta atual; o nome e o path
  conferem com os documentos em `infrastructure/terraform/access/`.
- O bucket remoto da stack 00 está acessível pela identidade atual. O bucket de
  imagens autorizado ainda não existe e deverá ser criado pela stack 02, sem
  adoção ou import de outro bucket.
- Para REST API com autenticação, a AWS recomenda preflight sem authorizer,
  porque o navegador normalmente não envia credenciais no `OPTIONS`. Em
  integração proxy, as respostas da Lambda também precisam devolver os headers
  CORS.
- Para Lambda com SQS, a AWS recomenda visibility timeout de pelo menos seis
  vezes o timeout da função, DLQ, `maxReceiveCount` de pelo menos cinco,
  consumidor idempotente e respostas parciais para repetir somente mensagens
  com falha.
- Para IAM, a AWS recomenda uma execution role por função com privilégio mínimo.
  A permissions boundary limita o máximo possível, mas as policies da role ainda
  precisam conceder explicitamente cada ação necessária.
- A AWS Service Authorization Reference confirma que
  `cognito-idp:CreateUserPool` não possui resource type aplicável e suporta as
  condições `aws:RequestTag` e `aws:TagKeys`. As ações posteriores sobre o user
  pool suportam restrição ao resource type `userpool`.
- A AWS Service Authorization Reference confirma que `TransactWriteItems` é uma
  operação da API autorizada pelas ações dos itens envolvidos (`PutItem`,
  `UpdateItem`, `DeleteItem` ou `ConditionCheckItem`), e não uma ação IAM própria.

## Riscos e trade-offs

- `Scan` no DynamoDB preserva a Sprint 2, mas custo e latência crescem com toda a
  tabela. Não será introduzido GSI porque isso mudaria o desenho de dados atual.
- A gravação do pedido `pending` e o envio à SQS não são uma transação única. Uma
  falha entre essas etapas pode deixar pedido pendente sem evento. Corrigir isso
  exigiria outbox ou outro desenho de eventos e fica fora desta recriação.
- URLs pré-assinadas evitam acesso público ao bucket, mas exigem TTLs curtos e
  CORS preciso. O frontend deve concluir o upload antes de a URL expirar.
- Uma root stack única simplifica o laboratório e mantém dependências explícitas,
  mas API, dados e compute compartilham o mesmo plano. A separação em states
  adicionais só se justifica quando os ciclos de vida divergirem.
- Arquivos por responsabilidade melhoram revisão, porém aumentam a quantidade de
  arquivos. Todos continuam na mesma root module e no mesmo state.
- Criar o bucket autorizado é necessário porque ele não existe hoje. Como nomes
  S3 são globais, uma ocupação externa entre revisão e apply pode bloquear a
  criação; não será escolhido um nome alternativo sem nova autorização.
- Logs das Lambdas e tracing ativo são requisitos e geram custo e permissões
  adicionais. O escopo será limitado aos três log groups previstos e às duas
  ações mínimas de telemetria do X-Ray. Access/execution logs do API Gateway
  ficaram fora do escopo para não introduzir uma role global de conta.
- A API mantém ID token sem scopes customizados para compatibilidade. Access
  tokens com scopes seriam mais expressivos, mas exigiriam resource server e
  mudanças no frontend/contrato.

## Divergências encontradas no ambiente atual

1. **Resolvido:** `cognito-idp:CreateUserPool` foi separado em `Resource "*"`,
   limitado pelas tags obrigatórias via `aws:RequestTag` e `aws:TagKeys`. As
   demais ações Cognito permanecem restritas ao user pool; o documento local e
   a inline policy publicada foram validados e conferidos.
2. `02-backend-stack/variables.tf` ainda usa o profile administrativo como
   default e declara configuração de `assume_role`. Isso conflita com o profile
   dedicado, que já assume a role correta.
3. `02-backend-stack/versions.tf` ainda faz um segundo `assume_role`, o que deve
   ser removido após aprovação.
4. Ainda não existe `backend.tf` na stack 02; state, chave, profile e lockfile
   não estão configurados.
5. A documentação geral e o catch-up sugerem nomes físicos antigos e um bucket
   de imagens derivado dinamicamente da conta. Eles conflitam com o prefixo
   `residencia-f06-` e com o bucket único autorizado pela policy atual.
6. O catch-up usa `maxReceiveCount` igual a três; para esta stack foi aprovado o
   valor cinco.
7. O catch-up permite qualquer header no CORS do bucket. O frontend atual envia
   `Content-Type`, portanto a implementação proposta pode restringir esse valor
   sem quebrar o fluxo.
8. O bucket de imagens autorizado não existe no momento da consulta. O bucket
   remoto de state existe e respondeu à verificação read-only.
9. A worktree já contém alterações na stack 01 e arquivos não rastreados. Eles
   serão preservados e ficarão fora de qualquer edição ou comando Terraform da
   stack 02.

## Perguntas em aberto

Não restam perguntas de decisão sobre origem CORS, retenção de logs ou redrive
da SQS. A correção IAM necessária foi publicada e validada.

## Checklist de aprovação

- [x] O contrato contém exatamente as sete operações de negócio esperadas.
- [x] Os quatro preflights `OPTIONS` sem Cognito e os headers CORS estão corretos.
- [x] Cognito com ID token e claims atuais pode ser preservado.
- [x] O fluxo `pending → SQS → transação → processed` está preservado.
- [x] A origem HTTPS do frontend foi informada e aprovada.
- [x] A retenção de 14 dias dos log groups das três Lambdas foi aprovada.
- [x] `maxReceiveCount` igual a cinco foi aprovado para a fila principal.
- [x] Stage `prod`, logs das três Lambdas, tracing ativo da API e das funções e
      PITR foram reconhecidos como requisitos confirmados, não como opções.
- [x] Foi aprovado não configurar access/execution logs do API Gateway, evitando
      criar uma role global fora do escopo IAM da stack.
- [x] O administrador separou somente `cognito-idp:CreateUserPool` em statement
      com `Resource "*"`, `aws:RequestTag` e `aws:TagKeys`, preservando a restrição
      das demais ações Cognito.
- [x] A policy IAM corrigida foi revisada e validada antes de
      qualquer HCL, `terraform init` ou `terraform plan`.
- [x] O layout e a responsabilidade de cada arquivo foram aprovados.
- [x] O state exclusivo, a chave da stack 02 e o lockfile foram aprovados.
- [x] O uso exclusivo do profile dedicado, sem segundo `assume_role`, foi aprovado.
- [x] Os nomes físicos, o path das roles e a boundary foram aprovados.
- [x] As policies inline específicas por função foram aprovadas.
- [x] O uso exclusivo do bucket de imagens autorizado foi aprovado.
- [x] As divergências atuais são conhecidas e podem ser corrigidas somente dentro
      de `02-backend-stack`.
- [x] Está entendido que aprovar o ADR não autoriza alterar policies, escrever
      HCL, executar `init`, `fmt`, `validate`, `plan` ou `apply`.

Nenhuma implementação Terraform deve começar enquanto este ADR permanecer sem
aprovação explícita. A correção IAM necessária já foi resolvida e validada. A
aprovação do ADR, isoladamente, não autoriza nova alteração das policies,
escrita de HCL ou execução de qualquer comando Terraform. Depois de uma
autorização posterior e específica para implementação, um eventual plano deverá
ser apresentado para revisão e nunca autorizará `apply` automaticamente.
