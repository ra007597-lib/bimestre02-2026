-- =====================================================================
-- TRABALHO 03 - OPERADORES E FUNÇÕES SQL - Sistema de Oficina Mecânica
--
-- Pré-requisito: script do Trabalho 01 já executado (tabelas e dados).
-- Este script não depende das functions do Trabalho 02.
-- =====================================================================


-- =====================================================================
-- COMPLEMENTO DE DADOS
-- As OS 8 (em andamento) e 9 (aberta) têm data_saida NULL, então o
-- UPDATE abaixo é seguro (CHECK data_saida >= data_entrada continua
-- válido). Datas relativas a CURRENT_DATE garantem retorno na Questão 8
-- (janela dos últimos 30 dias) mesmo se o script rodar meses depois.
-- O UPDATE é idempotente: pode ser reexecutado sem duplicar nada.
-- =====================================================================

UPDATE ordem_servico SET data_entrada = CURRENT_DATE - 10 WHERE id = 8;
UPDATE ordem_servico SET data_entrada = CURRENT_DATE - 3  WHERE id = 9;


-- =====================================================================
--                    BLOCO A - OPERADORES LÓGICOS E DE COMPARAÇÃO
-- =====================================================================

-- Questão 1. Precedência lógica com parênteses [AND, OR, ( )]
-- Regra de negócio: o gerente quer as OS CONCLUÍDAS ou EM ANDAMENTO que
-- entraram a partir de 01/10/2026 (movimento do mês corrente).
-- Com parênteses: (CONCLUIDA OU EM_ANDAMENTO) E entrada >= 01/10 -> 3 OS (6, 7 e 8).
-- Sem parênteses: o AND é avaliado antes do OR, e a condição vira
-- "CONCLUIDA OU (EM_ANDAMENTO E entrada >= 01/10)". O filtro de data deixaria
-- de valer para as concluídas e o resultado subiria para 8 OS (as 7 concluídas,
-- inclusive as de setembro, mais a OS 8).

SELECT os.id AS os,
       v.placa,
       os.status,
       os.data_entrada
FROM ordem_servico os
INNER JOIN veiculo v ON v.id = os.veiculo_id
WHERE (os.status = 'CONCLUIDA' OR os.status = 'EM_ANDAMENTO')
  AND os.data_entrada >= '2026-10-01'
ORDER BY os.id;


-- Questão 2. Negação e verificação de nulos [NOT IN, IS NULL]
-- Regra de negócio: listar as OS ainda pendentes na oficina, ou seja,
-- que não estão concluídas nem canceladas e que ainda não têm data de saída.
-- data_saida é a coluna opcional da tabela; comparar com "= NULL" retornaria
-- zero linhas (UNKNOWN), por isso o teste correto é IS NULL.

SELECT os.id AS os,
       v.placa,
       os.status,
       os.data_entrada
FROM ordem_servico os
INNER JOIN veiculo v ON v.id = os.veiculo_id
WHERE os.status NOT IN ('CONCLUIDA', 'CANCELADA')
  AND os.data_saida IS NULL
ORDER BY os.id;


-- Questão 3. Intervalos inclusivos e listas [BETWEEN, IN]
-- Regra de negócio: auditoria de setembro/2026, trazendo as OS que entraram
-- no mês e que foram concluídas ou canceladas (encerradas). BETWEEN é inclusivo
-- nas duas pontas e, como data_entrada é DATE (sem hora), não perde o dia 30.

SELECT os.id AS os,
       os.mecanico_id,
       os.data_entrada,
       os.status
FROM ordem_servico os
WHERE os.data_entrada BETWEEN '2026-09-01' AND '2026-09-30'
  AND os.status IN ('CONCLUIDA', 'CANCELADA')
ORDER BY os.data_entrada;


-- =====================================================================
--                    BLOCO B - BUSCAS TEXTUAIS COM PADRÕES
-- =====================================================================

-- Questão 4(a). Busca case-insensitive [ILIKE, %]
-- Regra de negócio: o balconista digita "filtro" em qualquer caixa e precisa
-- localizar todas as peças da família de filtros, em qualquer posição do nome.

SELECT p.id,
       p.nome AS peca,
       p.preco,
       p.estoque
FROM peca p
WHERE p.nome ILIKE '%FILTRO%'
ORDER BY p.nome;


-- Questão 4(b). Caractere único [_]
-- Regra de negócio: localizar veículos cuja placa (7 caracteres) tenha o
-- dígito 1 exatamente na 4ª posição (padrão Mercosul: LLL N L NN).
-- Cada _ representa exatamente 1 caractere, então o padrão fixa tamanho e posição.

SELECT v.id,
       v.placa,
       v.marca,
       v.modelo
FROM veiculo v
WHERE v.placa LIKE '___1___';


-- =====================================================================
--                  BLOCO C - FUNÇÕES MATEMÁTICAS E DE TEXTO
-- =====================================================================

-- Questão 5. Simulação numérica e arredondamentos [ROUND, TRUNC, CEIL, FLOOR]
-- Regra de negócio: simular reajuste de 8,5% no preço das peças. ROUND e TRUNC
-- diferem em centavos (ex.: óleo 5W30: 42,2065 vira 42,21 com ROUND e 42,20 com
-- TRUNC). CEIL e FLOOR mostram o reajuste arredondado para reais inteiros.
-- A coluna preco é NUMERIC, então ROUND/TRUNC com 2 argumentos funcionam sem cast.

SELECT p.nome AS peca,
       p.preco AS preco_original,
       p.preco * 1.085 AS preco_reajustado_exato,
       ROUND(p.preco * 1.085, 2) AS preco_com_round,
       TRUNC(p.preco * 1.085, 2) AS preco_com_trunc,
       CEIL(p.preco * 1.085) AS preco_teto_inteiro,
       FLOOR(p.preco * 1.085) AS preco_piso_inteiro
FROM peca p
ORDER BY p.nome;


-- Questão 6(a). Classificação por módulo [MOD]
-- Regra de negócio: dividir as peças em 3 lotes de contagem de inventário
-- (MOD do id por 3) e classificar o id como par ou ímpar para alternar
-- entre duas equipes de conferência.

SELECT p.id,
       p.nome AS peca,
       CASE WHEN MOD(p.id, 2) = 0 THEN 'Par' ELSE 'Ímpar' END AS paridade_id,
       MOD(p.id, 3) + 1 AS lote_contagem
FROM peca p
ORDER BY p.id;


-- Questão 6(b). Sorteio de registro ativo [ORDER BY RANDOM() LIMIT 1]
-- Regra de negócio: sortear um mecânico ATIVO para receber a premiação de
-- produtividade do mês. Mecânicos inativos ficam fora do sorteio.

SELECT m.id,
       m.nome AS mecanico_sorteado,
       m.especialidade
FROM mecanico m
WHERE m.ativo = TRUE
ORDER BY RANDOM()
LIMIT 1;


-- Questão 7. Concatenação, padronização e extração de strings
-- [CONCAT, UPPER, INITCAP, SPLIT_PART, LEFT]
-- Regra de negócio: gerar a etiqueta de identificação do veículo na recepção
-- (dono + veículo), com o nome do dono em caixa alta para a etiqueta, marca com
-- caixa padronizada, primeiro nome do cliente para o contato e prefixo da placa
-- para triagem.
-- CONCAT ignora NULL, então a etiqueta não vira NULL se algum campo faltar.

SELECT CONCAT(c.nome, ' - ', v.marca, ' ', v.modelo, ' (', v.placa, ')') AS etiqueta_veiculo,
       UPPER(c.nome) AS cliente_maiusculo,
       INITCAP(LOWER(v.marca)) AS marca_padronizada,
       SPLIT_PART(c.nome, ' ', 1) AS primeiro_nome,
       LEFT(v.placa, 3) AS prefixo_placa
FROM veiculo v
INNER JOIN cliente c ON c.id = v.cliente_id
ORDER BY c.nome, v.placa;


-- =====================================================================
--               BLOCO D - FUNÇÕES DE DATA/HORA E FORMATAÇÃO
-- =====================================================================

-- Questão 8. Extração temporal e janela de período [EXTRACT, DATE_TRUNC, INTERVAL]
-- Regra de negócio: painel da recepção com as OS abertas nos últimos 30 dias,
-- mostrando ano, mês e dia da semana (0 = domingo a 6 = sábado) da entrada, além
-- do primeiro dia do mês de referência para agrupamentos posteriores.

SELECT os.id AS os,
       os.data_entrada,
       EXTRACT(YEAR FROM os.data_entrada) AS ano_entrada,
       EXTRACT(MONTH FROM os.data_entrada) AS mes_entrada,
       EXTRACT(DOW FROM os.data_entrada) AS dia_semana_entrada,
       DATE_TRUNC('month', os.data_entrada)::DATE AS mes_referencia
FROM ordem_servico os
WHERE os.data_entrada >= NOW() - INTERVAL '30 days'
ORDER BY os.data_entrada;


-- Questão 9. Tempo decorrido e projeção futura [AGE, NOW(), + INTERVAL]
-- Regra de negócio: para cada OS concluída, mostrar há quanto tempo o veículo
-- saiu da oficina, o fim da garantia do serviço (saída + 90 dias) e a data
-- sugerida para a próxima revisão (saída + 6 meses), usada no contato pós-venda.

SELECT os.id AS os,
       v.placa,
       os.data_saida,
       AGE(NOW(), os.data_saida) AS tempo_desde_a_saida,
       (os.data_saida + INTERVAL '90 days')::DATE AS fim_da_garantia,
       (os.data_saida + INTERVAL '6 months')::DATE AS proxima_revisao
FROM ordem_servico os
INNER JOIN veiculo v ON v.id = os.veiculo_id
WHERE os.status = 'CONCLUIDA'
ORDER BY os.data_saida, os.id;


-- Questão 10. Relatório gerencial formatado [INNER JOIN, TO_CHAR, LPAD, FORMAT]
-- Regra de negócio: relatório de OS para a gerência, unindo OS, veículo, cliente,
-- mecânico e o total calculado dos itens (serviços + peças). Código da OS com zeros
-- à esquerda, data no padrão brasileiro, valor monetário com FM (sem espaços sobrando)
-- e linha-resumo montada com FORMAT. O INNER JOIN com os totais deixa de fora
-- OS sem itens (ex.: a OS 10, cancelada).

WITH itens AS (
    SELECT os_id, quantidade * valor_unitario AS subtotal FROM os_servico
    UNION ALL
    SELECT os_id, quantidade * valor_unitario AS subtotal FROM os_peca
),
total_os AS (
    SELECT os_id, SUM(subtotal) AS total
    FROM itens
    GROUP BY os_id
)
SELECT 'OS-' || LPAD(os.id::TEXT, 5, '0') AS codigo_os,
       TO_CHAR(os.data_entrada, 'DD/MM/YYYY') AS entrada_br,
       c.nome AS cliente,
       m.nome AS mecanico,
       TO_CHAR(t.total, 'FM"R$ "999G990D00') AS total_formatado,
       FORMAT('%s | %s (%s) | entrada em %s | total: R$ %s',
              'OS-' || LPAD(os.id::TEXT, 5, '0'),
              v.modelo,
              v.placa,
              TO_CHAR(os.data_entrada, 'DD/MM/YYYY'),
              TO_CHAR(t.total, 'FM999G990D00')) AS resumo_gerencial
FROM ordem_servico os
INNER JOIN veiculo v   ON v.id = os.veiculo_id
INNER JOIN cliente c   ON c.id = v.cliente_id
INNER JOIN mecanico m  ON m.id = os.mecanico_id
INNER JOIN total_os t  ON t.os_id = os.id
ORDER BY os.data_entrada, os.id;