
DROP VIEW IF EXISTS vw_cronograma_partidas CASCADE;
DROP VIEW IF EXISTS vw_painel_principal CASCADE;

DROP TABLE IF EXISTS historico_partidas CASCADE;
DROP TABLE IF EXISTS partidas CASCADE;
DROP TABLE IF EXISTS jogos CASCADE;
DROP TABLE IF EXISTS jogadores CASCADE;


CREATE TABLE jogadores (
    id_jogador SERIAL PRIMARY KEY,
    nickname VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(100) NOT NULL UNIQUE,
    senha VARCHAR(100) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Ativo',

    CONSTRAINT chk_status_jogador
    CHECK (status IN ('Ativo', 'Inativo', 'Banido'))
);


CREATE TABLE jogos (
    id_jogo SERIAL PRIMARY KEY,
    nome_jogo VARCHAR(100) NOT NULL UNIQUE,
    categoria VARCHAR(50) NOT NULL,
    descricao TEXT
);


CREATE TABLE partidas (
    id_partida SERIAL PRIMARY KEY,
    titulo VARCHAR(150) NOT NULL,
    id_jogador INT NOT NULL,
    id_jogo INT NOT NULL,
    data_agendamento TIMESTAMP NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'Agendada',
    data_criacao TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_partidas_jogadores
    FOREIGN KEY (id_jogador)
    REFERENCES jogadores(id_jogador),

    CONSTRAINT fk_partidas_jogos
    FOREIGN KEY (id_jogo)
    REFERENCES jogos(id_jogo),

    CONSTRAINT chk_status_partida
    CHECK (status IN ('Agendada', 'Em andamento', 'Concluida', 'Cancelada'))
);


CREATE TABLE historico_partidas (
    id_historico SERIAL PRIMARY KEY,
    id_partida INT NOT NULL,
    descricao TEXT NOT NULL,
    data_registro TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_historico_partidas
    FOREIGN KEY (id_partida)
    REFERENCES partidas(id_partida)
    ON DELETE CASCADE
);



CREATE OR REPLACE FUNCTION fn_buscar_jogadores(
    termo_busca TEXT
)
RETURNS TABLE (
    id_jogador INT,
    nickname VARCHAR(50),
    email VARCHAR(100),
    status VARCHAR(20)
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT
        j.id_jogador,
        j.nickname,
        j.email,
        j.status
    FROM jogadores AS j
    WHERE
        j.nickname ILIKE '%' || termo_busca || '%'
        OR j.email ILIKE '%' || termo_busca || '%'
    ORDER BY j.nickname;
END;
$$;


CREATE OR REPLACE FUNCTION fn_validar_partida()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    status_jogador VARCHAR(20);
BEGIN
    
    SELECT j.status
    INTO status_jogador
    FROM jogadores AS j
    WHERE j.id_jogador = NEW.id_jogador;


    IF NOT FOUND THEN
        RAISE EXCEPTION
        'Erro: jogador % não encontrado.',
        NEW.id_jogador;
    END IF;


    IF status_jogador <> 'Ativo' THEN
        RAISE EXCEPTION
        'Erro: o jogador % está % e não pode ser vinculado a uma partida.',
        NEW.id_jogador,
        status_jogador;
    END IF;


    NEW.data_criacao := CURRENT_TIMESTAMP;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validar_partida
BEFORE INSERT ON partidas
FOR EACH ROW
EXECUTE FUNCTION fn_validar_partida();


CREATE OR REPLACE FUNCTION fn_registrar_historico_partida()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO historico_partidas (
        id_partida,
        descricao,
        data_registro
    )
    VALUES (
        NEW.id_partida,
        'Partida cadastrada no sistema.',
        CURRENT_TIMESTAMP
    );

    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_registrar_historico_partida
AFTER INSERT ON partidas
FOR EACH ROW
EXECUTE FUNCTION fn_registrar_historico_partida();


INSERT INTO jogadores (nickname, email, senha, status)
VALUES
('ShadowBR', 'shadowbr@email.com', 'senha123', 'Ativo'),
('NinjaGame', 'ninjagame@email.com', 'senha456', 'Ativo'),
('ProPlayer', 'proplayer@email.com', 'senha789', 'Ativo');


INSERT INTO jogos (nome_jogo, categoria, descricao)
VALUES
('League of Legends', 'MOBA', 'Jogo competitivo de estratégia em equipes.'),
('Counter-Strike 2', 'FPS', 'Jogo de tiro competitivo em primeira pessoa.'),
('Valorant', 'FPS', 'Jogo tático de tiro com personagens e habilidades.');


INSERT INTO partidas (
    titulo,
    id_jogador,
    id_jogo,
    data_agendamento,
    status
)
VALUES
(
    'ShadowBR x NinjaGame',
    1,
    1,
    CURRENT_TIMESTAMP + INTERVAL '5 days',
    'Agendada'
),
(
    'NinjaGame x ProPlayer',
    2,
    2,
    CURRENT_TIMESTAMP + INTERVAL '10 days',
    'Agendada'
),
(
    'ProPlayer x ShadowBR',
    3,
    3,
    CURRENT_TIMESTAMP + INTERVAL '15 days',
    'Agendada'
);


CREATE OR REPLACE VIEW vw_painel_principal AS
SELECT
    j.nickname,
    p.titulo AS titulo_partida,
    g.categoria AS modalidade,
    p.data_agendamento,
    p.status AS status_partida
FROM partidas AS p
INNER JOIN jogadores AS j
    ON p.id_jogador = j.id_jogador
INNER JOIN jogos AS g
    ON p.id_jogo = g.id_jogo;


CREATE OR REPLACE VIEW vw_cronograma_partidas AS
SELECT
    p.id_partida,
    p.titulo AS titulo_partida,
    j.nickname AS jogador_responsavel,
    g.nome_jogo,
    g.categoria AS modalidade,
    p.data_agendamento,
    p.status AS status_partida,
    (p.data_agendamento::DATE - CURRENT_DATE)
        AS dias_restantes
FROM partidas AS p
INNER JOIN jogadores AS j
    ON p.id_jogador = j.id_jogador
INNER JOIN jogos AS g
    ON p.id_jogo = g.id_jogo
ORDER BY p.data_agendamento ASC;


SELECT * FROM vw_painel_principal;


SELECT * FROM vw_cronograma_partidas
ORDER BY data_agendamento ASC;


SELECT * FROM fn_buscar_jogadores('shadow');


SELECT * FROM historico_partidas
ORDER BY data_registro;


SELECT * FROM jogadores;


SELECT * FROM jogos;


SELECT * FROM partidas;
