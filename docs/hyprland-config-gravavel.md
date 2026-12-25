# Hyprland Lua gravável e efeito de vidro

## Objetivo

Este documento registra a integração entre:

- a configuração Lua do Hyprland;
- o Home Manager;
- o aplicativo `hyprbar-config`;
- o efeito de vidro (blur + transparência).

O arquivo ativo é:

```text
~/.config/hypr/hyprland.lua
```

Ele precisa ser um **arquivo regular gravável**, porque o aplicativo edita o
bloco `hyprbar-settings` com backup, validação Lua, substituição atômica e
recarga do compositor.

## Por que o `xdg.configFile` não é usado

O Home Manager publica arquivos declarados em `xdg.configFile` através do
`home-manager-files` no `/nix/store`. Mesmo quando a declaração usa
`text = builtins.readFile ./hyprland.lua`, o caminho final continua sendo um
symlink para o store, que é somente leitura.

O módulo `modules/home/hyprland.nix` portanto:

1. habilita o Hyprland com `configType = "lua"`;
2. não gerencia diretamente `hyprland.lua` com `xdg.configFile`;
3. instala o arquivo como regular na ativação do Home Manager;
4. só instala quando o arquivo não existe ou ainda é um symlink legado;
5. preserva edições feitas pelo usuário em rebuilds futuros.

A substituição é preparada em um arquivo temporário e concluída com `mv -Tf`.
Isso evita a janela em que o app poderia receber `ENOENT` (`No such file or
directory`) durante um rebuild.

## Efeito de vidro

O bloco gerenciado fica no final de `modules/home/hyprland.lua`:

```lua
-- hyprbar-settings:begin
hl.config({
    ["decoration.active_opacity"] = 0.9,
    ["decoration.blur.enabled"] = true,
    ["decoration.inactive_opacity"] = 0.9,
})
-- hyprbar-settings:end
```

O bloco é deliberadamente o último bloco de opções. Assim ele prevalece sobre
presets anteriores, como `hyprbar-mc.lua`.

O aplicativo interpreta:

- `decoration.blur.enabled = true` como blur ativo;
- `decoration.active_opacity = 0.9`;
- `decoration.inactive_opacity = 0.9`.

Esses valores não alteram regras de tela cheia nem regras específicas de
janelas; eles são as opções globais de decoração.

## Aplicação

Rebuild normal:

```sh
cd ~/nixos-install-kit/Meu-Nix
update
```

Se a autenticação por `sudo` não funcionar no terminal:

```sh
pkexec nixos-rebuild switch \
  --flake /home/pc120/nixos-install-kit/Meu-Nix#myrouter
```

Depois do rebuild, recarregue o Hyprland:

```sh
hyprctl reload
```

## Verificação

O caminho deve ser arquivo regular:

```sh
ls -l ~/.config/hypr/hyprland.lua
```

O resultado esperado começa com `-rw`, e não com `lrwx`.

Verifique o runtime:

```sh
hyprctl getoption decoration:blur:enabled
hyprctl getoption decoration:active_opacity
hyprctl getoption decoration:inactive_opacity
```

Resultado esperado:

```text
bool: true
float: 0.900000
float: 0.900000
```

Teste de gravação:

```sh
python3 - <<'PY'
from pathlib import Path
import os
import tempfile

path = Path.home() / ".config/hypr/hyprland.lua"
fd, temporary = tempfile.mkstemp(dir=path.parent, prefix=".write-test-")
os.close(fd)
os.unlink(temporary)
with path.open("ab"):
    pass
print("arquivo gravável")
PY
```

## Restaurar a versão do repositório

O módulo instala o comando `hyprland-config-reset`. Ele cria um backup
timestamped e copia a versão versionada para o arquivo ativo:

```sh
hyprland-config-reset
hyprctl reload
```

Use esse comando somente quando quiser descartar as edições locais atuais
depois de preservar o backup criado.

## Bloco gerenciado pelo aplicativo

O `hyprbar-config` pode editar apenas o bloco final identificado por:

```text
-- hyprbar-settings:begin
-- hyprbar-settings:end
```

Ele rejeita:

- marcadores duplicados;
- bloco que não esteja no final;
- JSON de valores inconsistente com as linhas Lua;
- nomes de opção inválidos;
- `debug.manual_crash`;
- alterações concorrentes no arquivo;
- Lua inválido segundo `luac -p`;
- gravação no destino somente leitura.

Antes de salvar, o app verifica `misc:disable_autoreload`, desativa essa
proteção somente quando necessário, salva um backup e recarrega o Hyprland
apenas depois da confirmação do usuário.

## Diagnóstico rápido

### O app diz que o arquivo não existe

Confira:

```sh
test -f ~/.config/hypr/hyprland.lua && echo OK
readlink ~/.config/hypr/hyprland.lua
```

Se for symlink, execute novamente o rebuild. Se ainda for necessário migrar
manualmente uma instalação antiga:

```sh
cp -a ~/.config/hypr/hyprland.lua \
  ~/.config/hypr/hyprland.lua.backup-$(date +%Y%m%d-%H%M%S)
hyprland-config-reset
```

### O blur está desligado

Confira erros de configuração:

```sh
hyprctl configerrors
```

Depois valide o bloco e recarregue:

```sh
grep -A10 'hyprbar-settings:begin' ~/.config/hypr/hyprland.lua
hyprctl reload
```

### O próximo rebuild sobrescreveu minhas alterações

Isso indica que o arquivo voltou a ser gerenciado como `xdg.configFile` ou
symlink. A declaração correta está em
`modules/home/hyprland.nix`: o arquivo deve ser instalado pelo hook de
ativação, não publicado pelo `xdg.configFile`.

## Commits desta solução

- `ddda59c`: efeito de vidro ligado e primeira conversão para `text`;
- `0a87595`: migração para arquivo regular instalado na ativação;
- `47b630c`: substituição atômica para eliminar a janela `ENOENT`.
