-- =====================================================================
-- TRABALHO 04 - TRIGGER E LOG - Sistema de Oficina Mecânica
-- Pré-requisito: script do Trabalho 01 já executado.
-- =====================================================================

-- =====================================================================
--                    1. CRIAÇÃO DA TABELA DE LOG
-- =====================================================================

-- Tabela: Log_Ordem_Servico
-- Objetivo: Guarda uma linha por alteração feita em ordem_servico.
-- os_id não tem FOREIGN KEY para o log sobreviver ao DELETE da OS.

CREATE TABLE log_ordem_servico (
    id               BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    operacao         VARCHAR(6)   NOT NULL CHECK (operacao IN ('INSERT', 'UPDATE', 'DELETE')),
    os_id            INT          NOT NULL,
    usuario          VARCHAR(100) NOT NULL DEFAULT current_user,
    data_hora        TIMESTAMP    NOT NULL DEFAULT now(),
    campos_alterados TEXT[],
    dados_antigos    JSONB,
    dados_novos      JSONB
);


-- =====================================================================
--                       2. FUNCTION DA TRIGGER
-- =====================================================================

-- Function da trigger: trata INSERT, UPDATE e DELETE.
-- No UPDATE, só grava se algum valor realmente mudou.

CREATE OR REPLACE FUNCTION fn_log_ordem_servico()
RETURNS TRIGGER AS
$$
DECLARE
    v_antigo  JSONB;
    v_novo    JSONB;
    v_campos  TEXT[];
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO log_ordem_servico (operacao, os_id, dados_novos)
        VALUES (TG_OP, NEW.id, to_jsonb(NEW));
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        v_antigo := to_jsonb(OLD);
        v_novo   := to_jsonb(NEW);

        IF v_antigo = v_novo THEN
            RETURN NEW;
        END IF;

        SELECT array_agg(n.key ORDER BY n.key)
          INTO v_campos
          FROM jsonb_each(v_novo)   n
          JOIN jsonb_each(v_antigo) o ON o.key = n.key
         WHERE n.value IS DISTINCT FROM o.value;

        INSERT INTO log_ordem_servico (operacao, os_id, campos_alterados, dados_antigos, dados_novos)
        VALUES (TG_OP, NEW.id, v_campos, v_antigo, v_novo);
        RETURN NEW;

    ELSE
        INSERT INTO log_ordem_servico (operacao, os_id, dados_antigos)
        VALUES (TG_OP, OLD.id, to_jsonb(OLD));
        RETURN OLD;
    END IF;
END;
$$
LANGUAGE plpgsql;


-- =====================================================================
--                             3. TRIGGER
-- =====================================================================

-- Trigger: AFTER, para só registrar alterações que passaram pelos CHECKs.

CREATE TRIGGER trg_log_ordem_servico
AFTER INSERT OR UPDATE OR DELETE ON ordem_servico
FOR EACH ROW
EXECUTE FUNCTION fn_log_ordem_servico();