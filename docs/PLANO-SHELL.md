# Plano: Yu como shell

Objetivo: o Yu aplicado inteiro pelo Ryoku, e não peça por peça. A lista de tipos de peça
vem de `/usr/share/ryoku/config/quickshell/shell/components.json`.

Já entregue: `bar`, `dock`, `launcher`, `osd`, `notification`, `sidebar`, `clipboard`,
`colorscheme`.

## 1. preset (aplicar o Yu com um clique)

- [x] Criar `package/data/presets/yu-panda-default.json`:

  ```json
  {
    "components": {
      "bar": "yu-panda",
      "dock": "yu-dock",
      "launcher": "yu-launcher",
      "osd": "yu-osd",
      "clipboard": "yu-clipboard",
      "notification": "yu-card",
      "sidebar": "yu-menu"
    },
    "settings": {}
  }
  ```

- [x] Declarar em `package/item.toml`:

  ```toml
  [[provides.preset]]
  id = "yu-panda-default"
  name = "Yu Panda"
  file = "data/presets/yu-panda-default.json"
  ```

- [x] `componentsOnly` saiu do `item.toml`: com ela o `ryostore` não aceita preset completo.
  O bar do preset é o id do item (`yu-panda`).
- [ ] Conferir na tela que o preset aplica as sete peças.

Pronto quando: `dev/package-local.sh check` passa, o preset aparece em Ryoku Settings e
aplica as sete peças.

## 2. settings (opções do Yu nos ajustes do Ryoku): adiado

Panda decidiu não fazer por enquanto, para não ter as mesmas opções em dois lugares.

- [ ] **Decidir antes:** os ajustes do Ryoku gravam no armazenamento do item
  (`"store": "item"`), e o Yu Settings grava em `~/.config/yu-panda/`. Sem uma ponte, são
  duas fontes para a mesma opção. Sugestão: expor no Ryoku só o estilo e um atalho para o
  Yu Settings, se o formato permitir.
- [ ] Verificar como um componente lê esse armazenamento (não verificado).
- [ ] Criar `package/data/settings/yu-settings.json` (`schema: 1`, `store`, `pages` com
  `sections` e `rows`).
- [ ] Declarar `[[provides.settings]]` no `item.toml` e ligar no `"settings"` do preset.
- [ ] Textos em inglês, com `pt_BR`.

Pronto quando: a opção mudada no Ryoku muda o Yu na hora, e o Yu Settings mostra o mesmo
valor.

## 3. powerMenu (bloquear, sair, suspender, reiniciar, desligar)

Referência: `shell/modules/power/PowerMenu.qml`, o do Ryoku.

- [x] Criar `package/qml/components/powerMenu/yu-power/` com `Main.qml` e `component.toml`.
- [x] Contrato de controller: `show(mon)`, `hide()`, `toggle(mon)`, `stateDump()`. A janela
  só existe enquanto está aberta.
- [x] Ações: Lock e Suspend rodam direto (`SessionActions.run`). Log out, Reboot e Power off
  pedem confirmação (`ShellState.askSessionAction`).
- [x] Desenhar nos 4 estilos. Partir do menu de energia do `yu-bar` e compartilhar pelo
  `dev/sync-shared.sh`, sem editar cópias.
- [x] Teclado: setas, Enter e Esc.
- [x] Criar `dev/power-e2e.sh`, sem executar nenhuma ação de energia de verdade.
- [x] Incluir `"powerMenu": "yu-power"` no preset.

Pronto quando: `ryoku-shell power` abre o menu do Yu nos 4 estilos e o e2e passa.

## Depois

`wallpaperPicker`, `cheatsheet`, `recording`, `overview`, `desktopWidgets`, `lockscreen`,
`polkit`. `lockscreen` e `polkit` mexem com senha: pedem plano de arquitetura antes.
