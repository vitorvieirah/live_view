============================================================================================
MEM - Live View Monitor (2026)
============================================================================================

O MEM (Meu Espaço no Ministério) é um ecossistema de monitoramento híbrido projetado para integrar o Reaper DAW com dispositivos móveis em tempo real. Ele fornece aos músicos e técnicos uma interface visual dinâmica para letras, cifras, guias de estrutura e notas personalizadas.  

---------------------------
🚀 Componentes Principais
---------------------------

1. Motor Híbrido (.lua)
O coração do sistema é um script robusto em Lua que roda dentro do Reaper.
    - Processamento de Dados:Ele monitora constantemente o projeto, extraindo informações de trilhas específicas como lyrics, chords, dynamics, cues e notes.

    - Comunicação: Utiliza o ProjExtState do Reaper para transmitir dados de execução (como o progresso da música e o próximo acorde) para a interface web.
    
    - Antecipação Inteligente: O motor calcula visualizações antecipadas (ex: 0.5s para cifras e 1s para letras) para garantir que o músico veja a informação antes do tempo de execução.

2. Interfaces Visuais (HTML/JS)
As interfaces são páginas web leves que interpretam os dados do motor:
    - Monitor do Cantor: Focado em letras grandes, barra de progresso da região atual e uma timeline das próximas seções da música (Intro, Verso, Refrão).
    
    - Live View (Músicos): Uma central completa que exibe o grid de acordes atual e próximo, VU de dinâmica (intensidade), guias de estrutura (Cues) e o "Post-it" de notas técnicas.

---------------------
📱 Conexão e Acesso
---------------------

O sistema utiliza tecnologias modernas de web para garantir portabilidade e rapidez:
    - QR Code: Facilita o acesso rápido dos músicos. Ao escanear o código no palco, o dispositivo é direcionado imediatamente para o endereço IP do servidor local que hospeda o sistema.
    
    - PWA (Progressive Web App): As interfaces são configuradas como PWAs. Isso permite que o músico "instale" o monitor no celular como se fosse um aplicativo nativo, removendo as barras de navegação do browser e garantindo operação em tela cheia.
    

----------------------------------
🌐 Configuração de Rede (Crítico)
----------------------------------

Para o funcionamento estável do MEM, a infraestrutura de rede é o ponto mais importante:

[!IMPORTANT]
Rede Dedicada e DHCP EstáticoÉ obrigatório criar uma rede Wi-Fi dedicada apenas para o sistema de monitoramento.
    - DHCP Dedicado: Configure o roteador para atribuir IPs fixos (Reservation) aos dispositivos ou utilize uma faixa de IP que não sofra interferência.
    
    - Estabilidade do Sinal: Isso evita latência na comunicação via wwr_req_recur (que ocorre a cada 30ms) e previne quedas de conexão que causariam a leitura recorrente ou travamentos na atualização dos dados.


1. Camada de Inicialização (Reaper)
-----------------------------------
Esta é a origem do sistema, onde o servidor é configurado e a interface de acesso é disparada.

    - Script Lua - "mem_qrcode.lua" (MEM LIVE VIEW - QR WINDOW CLEAN): Atua como o "launcher" do sistema.
        - Depende do arquivo de configuração reaper.ini para identificar a porta do servidor Web (csurf_ws_port).

        - Depende do sistema operacional para identificar o IP da rede e abrir o navegador (Chrome).

        - Chama o arquivo qr.html passando o endereço IP e a porta via URL.

2. Camada de Conectividade (QR Code)
------------------------------------
Esta parte garante que os dispositivos móveis consigam entrar na rede local de maneira fácil e rápida.

    - Arquivo HTML - "qr.html": Página de entrada exibida no computador host qaundo o stript lua(mem_qrcode.lua) é acionado.

        - Depende da biblioteca qrcode.min.js para converter o texto em imagem.

        - Depende do script interno para capturar o window.location.origin e redirecionar os clientes para home.html


3. Camada de Aplicação Progressiva (PWA) - "Embalar para os celulares"
-----------------------------------------------------------------------
Estrutura que permite ao sistema funcionar como um aplicativo instalado, garantindo persistência e acesso offline.

    - Arquivo JSON - "manifest.json": Define a identidade visual do app.

        - Depende do arquivo de imagem logo_mem_quadrada.png localizado em /mem-lv/assets/logo/.

        - Aponta para /home.html como a página de inicialização.

    - Arquivo JS - "register-sw.js": Script de registro no navegador.

        - Depende da existência do arquivo service-worker.js no diretório raiz.

    - Arquivo JS - "service-worker.js": Gerencia o cache e performance.

        - Depende de uma lista de arquivos essenciais para funcionar (Cache Assets):
            - home.html
            - view_cantor_v4.html
            - view_keys_v2.1.html
            - qr.html
            - manifest.json
            - register-sw.js
            - "Todas os outro arquivos que forem criados na raiz do projeto
            devem ser incluidos aqui a baixo"

    Resumo de Fluxo de DependênciaReaper 

        1. (Lua) -> localiza porta e IP.
        
        2. Navegador Host -> carrega qr.html + qrcode.min.js.
        
        3. Smartphone do Usuário -> acessa home.html via QR Code.
        
        4. home.html -> dispara register-sw.js -> ativa service-worker.js.
        
        5. Service Worker -> consome o manifest.json e armazena as telas de visualização (view_cantor, view_keys, etc).  


