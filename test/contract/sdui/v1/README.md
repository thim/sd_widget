# Contrato SDUI v1 — kanvas → sd_widget

O kanvas exporta telas como JSON que o [sd_widget](https://github.com/thim/sd_widget)
renderiza em Flutter. Este diretório é a **fonte da verdade** desse formato; o sd_widget
guarda uma cópia em `test/contract/sdui/v1/` e roda os mesmos exemplos nos testes dele.

| Arquivo | O que é |
|---|---|
| `schema.json` | JSON Schema (draft 2020-12) de todos os nós e propriedades |
| `fixtures/*.json` | Exemplos — cada tipo e cada recurso planejado aparece em pelo menos um |
| `fixtures/manifest.json` | Para cada exemplo: tipos usados, recursos planejados e status. **Gerado**, não edite à mão |

## Formato

Cada nó é `{"type": "<tipo>", "data": {…}}` — exatamente o que o `defaultWidget()` do
sd_widget já entende. A raiz pode ser um nó ou uma lista de nós. Só a raiz pode ter, além
disso, `"sdui": 1` (versão) e `"meta"` (origem, arquivo, frame, avisos do exportador); o
sd_widget ignora chaves além de `type`/`data`, então isso não quebra nada.

```json
{"sdui": 1, "meta": {"source": "kanvas", "name": "Tela inicial"},
 "type": "column", "data": {"spacing": 16, "children": [
   {"type": "text", "data": {"text": "Olá", "fontSize": 28, "fontWeight": 700}}
 ]}}
```

### Convenções

- **Unidades**: 1 px do kanvas = 1 dp (pixel lógico) do Flutter.
- **Cores**: `#RGB`, `#RRGGBB` ou `#AARRGGBB` — alfa **primeiro**, como no Flutter
  (`Color(0xAARRGGBB)`). O kanvas converte do RGBA interno ao exportar.
- **Tamanhos** (`width`, `height`): número ≥ 0 ou `"infinity"` (ocupa o espaço disponível).
- **Espaçamentos** (`padding`, `margin`): número, `[horizontal, vertical]`,
  `[esquerda, topo, direita, base]` ou `{left, top, right, bottom}`.
- **Ações** (`button`, `tap`): `type` é `push_named`, `open_webview`, `open_url`, `pop` ou
  `custom` — os nomes que o `SDActionType` realmente lê (o README do sd_widget cita
  `push_webview`/`push_external`, que caem em `custom`). `event` opcional com `name` e `metadata`.
- **Chaves desconhecidas são erro** no schema: pega erro de digitação no exportador. A
  única exceção é `item_data`, que o próprio sd_widget injeta em listas.

## Status dos recursos

Todo o v1 é suportado pelo sd_widget (fase 1). Os exemplos têm status `current` e rodam
nos testes do sd_widget.

`"x-status": "planned"` continua disponível para recursos novos: marque no schema o que o
sd_widget **ainda não** suporta. O exemplo que usa o recurso fica `planned` no manifesto e
pulado nos testes do sd_widget; ao implementar, remova a marca e regenere o manifesto.

Comportamento de `decoration`: sem `borderColor` e sem `width` não há borda (antes da
fase 1 o sd_widget sempre desenhava uma borda preta de 1 px).

## Como o kanvas mapeia

Implementado em `kanvas_sdui::export` (fase 2). A fixture `20-exportado-do-kanvas.json` é gerada pelo
exportador a partir de uma tela montada com o modelo do kanvas
(`cargo run -p kanvas-sdui --example export_demo`) e um teste garante que ela não fica
desatualizada.

| kanvas | SDUI |
|---|---|
| Frame com auto-layout coluna/linha | `container` (tamanho, fundo, raio, borda, padding, `clip`) + `column`/`row` com `spacing`, alinhamentos e `mainAxisSize` (*Abraçar* → `min`) |
| Frame raiz | `container` com `"infinity"` nos dois eixos (ocupa a tela); `RootSize::Fixed` mantém o tamanho do kanvas |
| Frame com grid (N colunas) | `column` de `row`s com uma célula `expanded` por item (última linha completada com células vazias); *Preencher* ocupa a célula, fixo fica no início |
| Frame com *quebrar linha* | `wrap` (`spacing`, `runSpacing` = espaço entre linhas, alinhamentos) |
| Filho com posição absoluta (em auto-layout) | o fluxo vai num `sized_box` dentro de um `stack`, e o filho num `positioned` por cima (posição sem o padding) |
| Frame sem auto-layout | `container` + `stack`, filhos em `positioned`; as **restrições** de cada filho viram os lados: início = `left`/`top`, fim = `right`/`bottom`, esticar = os dois lados, centro = área inteira + `container` centralizado (com `margin` se estiver fora do centro); escala vira esticar com aviso |
| Grupo | achatado: os filhos entram direto no `stack` do frame; dentro de auto-layout vira um `stack` do tamanho dos filhos |
| Filho *Preencher* no eixo principal | `expanded` |
| Filho *Preencher* no eixo cruzado | `crossAxisAlignment: stretch` no pai, ou `sized_box` com `"infinity"` |
| Retângulo / elipse | `container` com `decoration` (`shape: circle` na elipse circular); elipse não circular vira `svg` |
| Texto | `text` com estilo explícito (fonte, tamanho, peso arredondado para centena, alinhamento, altura de linha, cor; preto sem preenchimento); `sized_box` quando o tamanho é fixo |
| Imagem | `image` com a URL pública do asset |
| Path | `svg` com o SVG em texto (preenchimento e borda) |
| Opacidade < 1 / rotação ≠ 0 | `opacity` / `rotate` em volta do nó |
| Interação de protótipo | `tap` em volta do nó: *Ir para tela* → `push_named` com a rota da tela (`/` + nome sem acentos, também em `meta.route`), *Voltar* → `pop`, *Abrir URL* → `open_url`, *Evento do app* → `custom` com `event.name` |
| Tamanho mínimo/máximo | `container` com `minWidth`/`maxWidth`/`minHeight`/`maxHeight` em volta do nó |
| Cor vinculada a variável (token) | `{"token": "cor/primaria"}` no lugar do hex; a raiz ganha `theme` com o valor de cada token usado em cada modo (`default` = modo ativo no kanvas). O app escolhe o modo (`themeMode` no sd_widget) |
| Número, tipografia e texto vinculados | exportados já resolvidos no modo ativo (não mudam por modo no app) |
| Variante de componente | instância exporta o conteúdo da variante escolhida |
| Texto com campos (`Olá, $user.name`) | `text` com o template; o app resolve com os dados da tela (`$$` = `$`; `${0.nome}` para começo numérico) |
| Imagem com origem por campo | `image.url` com o template (`$user.avatar`), sem `asset_base` |
| Frame que repete (*Repetir para cada item de*) | `repeat` no lugar do 1º filho (modelo = `item`), com `source`, `direction`, `spacing` e `crossAxisAlignment`; dentro do item valem `$item.campo` e `$index` |
| Dados de exemplo da tela | `meta.sample` (o app passa os dados reais no mesmo formato) |
| Instância de componente | v1: conteúdo copiado no lugar; templates com `ref` ficam para depois |
| Oculto | não exportado |

O que não tiver equivalente vira aviso em `meta.warnings`, nunca um JSON inválido:
várias camadas de preenchimento (vai a de cima), várias bordas (vai a primeira), borda
central/externa (vira interna), rotação dentro de auto-layout (gira, mas não muda o espaço
ocupado), borda em texto, preenchimento em imagem.

## Evoluindo o contrato

1. Edite `schema.json` e/ou adicione um exemplo em `fixtures/`.
2. Regenere o manifesto: `cargo run -p kanvas-sdui --example manifest`.
3. `cargo test -p kanvas-sdui` confere: exemplos válidos, manifesto correto e todo tipo e
   recurso planejado coberto por algum exemplo.
4. No sd_widget: `tool/sync_contract.sh <ref>` copia esta pasta e os testes rodam os
   exemplos `current`.

Mudanças incompatíveis viram `v2/` (e `"sdui": 2`); o v1 continua sendo aceito.
