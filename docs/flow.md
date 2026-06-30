# Fluxo de Execução

## Inicialização

1. O REAPER abre o projeto.
2. O script Lua é carregado.
3. O servidor HTTP interno inicia.
4. O navegador acessa o link.

## Durante a música

1. O REAPER move o playhead.
2. O Lua identifica a posição.
3. O Lua atualiza os dados.
4. O JavaScript consulta o servidor.
5. A tela é atualizada.

## Encerramento

1. O REAPER para.
2. O servidor encerra.