/**
 * ============================================================
 * SISTEMA: MEU ESPAÇO NO MINISTÉRIO (MEM)
 * ARQUIVO: mem_core.js (O Cérebro da Comunicação)
 * DESCRIÇÃO: Motor de busca de dados via API Web do Reaper.
 * ============================================================
 */

// [SEÇÃO: CONFIGURAÇÕES DE CONEXÃO]
const SISTEMA_ID = "MEM_SISTEMA";

// [SEÇÃO: FUNÇÃO DE BUSCA (FETCH)]
/**
 * Solicita um dado específico guardado no ProjExtState do Reaper.
 * @param {string} campo - O nome do dado (ex: "regiao", "letra").
 * @returns {Promise<string>} - O valor retornado pelo Reaper.
 */
async function obterDadoDoReaper(campo) {
    try {
        // A URL '/_/' é o atalho para a API de comandos do Reaper
        const url = `/_/PROJEXTSTATE;${SISTEMA_ID};${campo}`;
        
        const resposta = await fetch(url);
        const textoCompleto = await resposta.text();
        
        /**
         * [SUBSEÇÃO: TRATAMENTO DE DADOS]
         * O Reaper responde separado por TAB (\t):
         * Formato: PROJEXTSTATE \t SISTEMA_ID \t campo \t VALOR
         */
        const partes = textoCompleto.split('\t');
        
        // Retornamos a parte 3 (o valor real) ou um traço se estiver vazio
        return partes[3] || "---";

    } catch (erro) {
        console.error("Erro na comunicação MEM:", erro);
        return null; // Retorna null para indicar erro de conexão
    }
}