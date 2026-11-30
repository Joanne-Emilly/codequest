# Validação do piloto de Banco de Dados

## Para revisar
Abra piloto.html?demo=1 na prévia. Use Lia para consultar e enviar, Professora para avaliar, Lia para ler a devolutiva e reenviar. Rui inicia sem evidência. Use o mesmo navegador; os três perfis fictícios compartilham uma demonstração local. Não digite dados pessoais. Na integração com Supabase, o papel vem da sessão e o banco restringe as linhas visíveis. Em ambiente com o esquema base instalado, a migração adicional é database/migrations/evidencias_bncc.sql.

| Cenário | Resultado observado |
|---|---|
| Celular 390 × 844 e computador 1280 × 800 | Chromium executou o percurso. A largura mobile coube na janela. O primeiro Tab alcançou o link de retorno. Não houve auditoria completa com leitor de tela. |
| Exercício e quiz | SQLite executou a contagem guiada; foi possível escolher o recorte correto. Biblioteca tem três registros de novembro incluindo cancelamentos. Laboratório lidera com duas confirmadas, contra uma da Biblioteca. |
| Entrega, devolutiva, reenvio | Lia enviou consulta e justificativa. Professora selecionou turma e habilidade, marcou apoio nos dois critérios e registrou retomada. Lia recebeu a orientação e enviou segunda versão. Ambas persistiram após recarregar. |
| Falha ao salvar | Uma exceção foi injetada na gravação da primeira entrega. A tela manteve o texto, informou a falha e permitiu nova tentativa. |
| Isolamento e permissões | No navegador, Rui visualizou zero tentativas de Lia. Em PostgreSQL isolado (PGlite), o esquema completo e a migração foram executados. Três identidades com papel SQL authenticated simularam estudante, docente e terceiro. O terceiro não leu a produção nem pôde avaliá-la. A professora da turma avaliou e a aluna leu a devolutiva. |
| Histórico e XP | Em PostgreSQL, repetir o mesmo identificador foi rejeitado e duas versões distintas foram preservadas. O fluxo não criou registros de XP. Edição direta da evidência foi rejeitada. |
| Dependências | No teste automatizado, o arquivo sql-asm.js da mesma versão npm foi servido localmente no lugar do CDN. A prévia usa o CDN. |
| Pendência para homologação | O plano do projeto não oferece branch de Supabase. O ciclo entre duas sessões reais do Supabase Auth, em aparelhos diferentes, e uma falha de rede real após confirmação da gravação ainda precisam de homologação em banco de testes. A demonstração com perfis locais não autentica pessoas. |

O banco e o domínio de produção não fazem parte desta publicação de revisão.
