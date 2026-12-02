USE db_vendas;
SELECT nome, email, telefone, data_cadastro FROM dim_cliente LIMIT 10;
SELECT nome_produto, categoria, preco_lista FROM dim_produto LIMIT 10;

DESCRIBE dim_cliente;
DESCRIBE dim_produto;

SELECT nome, LOWER(NOME) AS nome_minusculo, UPPER(nome) AS nome_maiusculo -- UPER ótimo para unidade federativa
FROM dim_cliente
LIMIT 10;

SELECT concat('[',nome, ']') AS antes, concat('[', TRIM(nome), ']') AS depois  
FROM dim_cliente
WHERE nome <> TRIM(nome)
LIMIT 10;

SELECT nome_produto, LEFT(nome_produto, 8) AS codigo, RIGHT(nome_produto, 5) AS ultimos_5 -- LEFT semre tamanho 8, o nome, o right não éa melhor opção
from dim_produto
LIMIT 10;

-- Substring - funçãpo para dizer exatamente que vai pegar
SELECT nome_produto,
	POSITION(' ' IN nome_produto) AS posicao_espaco, -- pega posição onde está o primeiro espaço em branco e traz tudo que está depois
    SUBSTRING(nome_produto, 10) AS nome_sem_codigo -- 1o pq não quer pegar o espaço em branco, só a partir da posição 10
    FROM dim_produto
    LIMIT 10;
    
    SELECT nome_produto, preco_lista 
    FROM dim_produto 
    ORDER BY preco_lista 
    DESC LIMIT 100;  -- Preço vem sem sentido, está como varchar, número é alinhado com a direita, não esquerda
    
    SELECT nome_produto, CAST(preco_lista AS DECIMAL (10, 2)) AS preco
    FROM dim_produto 
    ORDER BY preco
    DESC LIMIT 100;
    
	SELECT data_cadastro, CAST(data_cadastro AS DATE) AS cadastro_como_data -- DATE TIME, DATE, TIME
    FROM dim_cliente
   LIMIT 3;
   
   SELECT data_venda, NOW() AS agora, CURDATE() AS hoje, -- p pegar a data e hora de hoje e hora de agora
	DATEDIFF(CURDATE(), data_venda) AS dias_desde_a_venda
    FROM fato_vendas
    LIMIT 10;
    
    -- Funções para tirar parte da data
   SELECT data_venda, YEAR(data_venda) AS ano, 
		MONTH(data_venda) AS mes,
		DAY(data_venda) AS dia
        FROM fato_vendas
        LIMIT 10;
        
SELECT data_venda, DATE_FORMAT(data_venda, '%d/%m/%Y') AS data_brasileira
FROM fato_vendas
LIMIT 10;
        
        -- Formatação de números
SELECT valor_total, FORMAT(valor_total, 2) AS valor_formatado
FROM fato_vendas
LIMIT 5;

-- FAXINA DOS DADOS
SET SQL_SAFE_UPDATES = 0; -- Tira trava anti jr, consegue fazer delete e update sem where
-- BACKUP
CREATE TABLE dim_produto_bkp AS SELECT * FROM dim_produto;
CREATE TABLE dim_cliente_bkp AS SELECT * FROM dim_cliente; -- Faz backup

-- Tirar nomes dos clientes (cliente ID)
UPDATE dim_cliente
SET nome = CONCAT('Cliente ', id_cliente); -- EXECUTA APENAS 1X

-- COMO VER O QUE FEZ
SELECT * FROM dim_cliente LIMIT 10;

-- Atualizar e-mail (anonimizando) - no PBI pode ocultar os dados, mas se não quiser que a pessoa saiba, faz isso antes
-- Depois apaga esse backup da máquina, se precisar deoutra cópia pede ao TI, não apaga da central
UPDATE dim_cliente
SET email = CONCAT('cliente_', id_cliente, '@cliente.com.br');

-- Verificar telefone
SELECT telefone, CONCAT(SUBSTRING(telefone, 2, 2), SUBSTRING(telefone, 6, 5), RIGHT(telefone, 4)) AS como_ficara
FROM dim_cliente
WHERE telefone LIKE '(%'
LIMIT 5; -- o certo é anonimizar telefone, mas vamos arrumar eles 


SELECT CHAR_LENGTH(telefone) -- CAso específico se não tivesse uso do primeiro 9 no estado
FROM dim_cliente
WHERE telefone LIKE '(%'
LIMIT 5;

-- AGORA MUDAR NO BANCO DE DADOS (executa apenas 1x)
UPDATE dim_cliente
SET telefone = CONCAT(SUBSTRING(telefone, 2, 2), SUBSTRING(telefone, 6, 5), RIGHT(telefone, 4))
WHERE telefone LIKE '(%'; -- Se passa alguma coisa batida dá para resolver no Power BI

SELECT * FROM dim_cliente;

DESCRIBE dim_cliente; 

-- ALTER TABLE é DDL, modifica a estrutura da tabela - EXECUTA SÓ 1X
-- É DO TIPO DDL, MUDA A ESTRUTURA, NÃO O DADO
ALTER TABLE dim_cliente
MODIFY data_cadastro DATE NOT NULL;

-- Problema dos nomes das categorias escritos de formas variadas - PADRONIZAR
-- DESCOBRIR SE É SENSITIVO A ACENTO E LETRAS MAIÚSCULAS E MINÚSCULAS
-- SE FOSSE SENSITIVO SERIA UMA REGRA PARA CADA SITUAÇÃO
SELECT categoria COLLATE utf8mb4_bin AS categoria_gravada, COUNT(*) AS qtd
FROM dim_produto
GROUP BY categoria COLLATE utf8mb4_bin
ORDER BY categoria_gravada;

-- CRIA REGRA ÚNICA PQ O BANCO NÃO É SENSÍVEL
UPDATE dim_produto
SET categoria = CASE categoria
                  WHEN 'Beleza'             THEN 'Beleza'
                  WHEN 'Casa e Decoração'   THEN 'Casa e Decoração'
                  WHEN 'Eletrônicos'        THEN 'Eletrônicos'
                  WHEN 'Esportes'           THEN 'Esportes'
                  WHEN 'Livros e Papelaria' THEN 'Livros e Papelaria'
                  WHEN 'Moda'               THEN 'Moda'
                  ELSE categoria
                END; -- Mais fácil fazer no SQL que no power BI ou excel
                
SELECT * FROM dim_produto;

SELECT categoria COLLATE utf8mb4_bin AS categoria_gravada, COUNT(*) AS qtd
FROM dim_produto
GROUP BY categoria COLLATE utf8mb4_bin
ORDER BY categoria_gravada;

SELECT LEFT(nome_produto, POSITION(' ' IN nome_produto) - 1)   AS codigo, -- ´1 pra pegar o começo, pq não tem espaço em branco no começo
       SUBSTRING(nome_produto, POSITION(' ' IN nome_produto) + 1) AS nome -- pra pegar o nome depois do espaço em branco
FROM dim_produto
LIMIT 5; -- Precisa transformar em 2 colunas novas, código do produto depois do ID do produto

DESCRIBE dim_produto; 

ALTER TABLE dim_produto
ADD COLUMN codigo_produto VARCHAR(10) AFTER id_produto;

UPDATE dim_produto
SET codigo_produto = LEFT(nome_produto, POSITION(' ' IN nome_produto) - 1); -- define código do produto usando left

SELECT * FROM dim_produto;

-- AGORA PRECISA CORRIGIR O NOME DO PRODUTO, NÃO É PRA TER MAIS O CÓDIGO JUNTO
UPDATE dim_produto
SET nome_produto = SUBSTRING(nome_produto, POSITION(' ' IN nome_produto) + 1); -- o update daria errado se não fizesse o alter table anterior

-- ANTES DE DAR UPDATE TESTA O SELECT ANTES !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
SELECT * FROM dim_produto;

-- O CÓDIGO DO PRODUTO PRECISA SER NOT NULL, PRECISA OBRIGAR A PESSOA A COLOCAR O CÓDIGO
ALTER TABLE dim_produto
MODIFY codigo_produto VARCHAR(10) NOT NULL,
ADD UNIQUE (codigo_produto);

DESCRIBE dim_produto;

-- Campo preço lista está como texto
ALTER TABLE dim_produto
MODIFY preco_lista DECIMAL(10, 2) NOT NULL;

DESCRIBE dim_produto;

-- Problema de cliente não identificado - criar cliente 'não identificado', ID -1
-- Primeiro inserir cliente não identificado
INSERT INTO dim_cliente
       (id_cliente, nome, email, telefone, genero, data_nascimento, cidade, estado, data_cadastro)
VALUES (-1, 'Cliente não identificado', 'nao.informado@semcadastro.com', '00000000000',
        'Não informado', '1900-01-01', 'Não informado', 'NA', '1900-01-01');
        
-- Agora dá update para todos que sejam nulos, faz adição do id -1
UPDATE fato_vendas
SET id_cliente = -1
WHERE id_cliente IS NULL;

SELECT * FROM fato_vendas
WHERE id_cliente = -1;

-- Fazer uma coisa para que isso não se repita, fazer ALTER TABLE dizendo que o campo id cliente não pode ser nulo
ALTER TABLE fato_vendas
MODIFY id_cliente INT NOT NULL;

DESCRIBE fato_vendas;