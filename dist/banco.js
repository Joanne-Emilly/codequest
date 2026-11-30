export const schoolDatabase = "CREATE TABLE turmas(sigla TEXT PRIMARY KEY, sala TEXT NOT NULL);\nINSERT INTO turmas VALUES ('1A','Biblioteca'),('2A','Laboratório');\nCREATE TABLE alunos(id INTEGER PRIMARY KEY, nome TEXT NOT NULL, turma TEXT REFERENCES turmas(sigla), email TEXT);\nINSERT INTO alunos VALUES (1,'Lia','2A',NULL),(2,'Rui','1A','rui@escola.test'),(3,'Bia','2A',NULL);";
export const databaseUnits = [
  {
    "title": "Entidades, atributos e chaves",
    "source": "Banco de Dados (Arqué, 2023), p. 52–65 e 76–88.",
    "lesson": "No modelo da escola, Aluno e Turma são entidades. Nome é um atributo. A chave primária id distingue alunos de mesmo nome. A chave estrangeira alunos.turma aponta para turmas.sigla. Uma turma reúne vários alunos.",
    "example": "Turma (1) — (N) Aluno",
    "question": "Qual atributo identifica uma matrícula mesmo quando há homônimos?",
    "options": [
      "nome",
      "id",
      "sala"
    ],
    "answer": 1,
    "quiz": "Onde fica a chave estrangeira nessa relação?",
    "quizOptions": [
      "Na tabela alunos",
      "No nome do estudante",
      "Nas duas chaves primárias"
    ],
    "quizAnswer": 0,
    "practice": "Liste id e nome de todos os alunos em ordem crescente de id.",
    "starter": "SELECT id, ... FROM alunos",
    "expected": "1 | Lia\n2 | Rui\n3 | Bia",
    "hint": "Separe as duas colunas com vírgula.",
    "check": null,
    "additionalSetup": ""
  },
  {
    "title": "Normalizar o cadastro",
    "source": "Banco de Dados (Arqué, 2023), p. 59–73.",
    "lesson": "Se a sala de uma turma for repetida em cada matrícula, uma mudança exige várias correções. Guardar a sala em turmas permite alterá-la em um único registro. Cada matrícula referencia a sigla da turma.",
    "example": "turmas(sigla, sala)  ·  alunos(id, nome, turma, email)",
    "question": "Que informação depende da turma neste modelo?",
    "options": [
      "Nome do aluno",
      "E-mail do aluno",
      "Sala da turma"
    ],
    "answer": 2,
    "quiz": "Se a sala de 2A mudar, onde atualizar?",
    "quizOptions": [
      "Em todas as matrículas",
      "Na linha de 2A em turmas",
      "No id de cada aluno"
    ],
    "quizAnswer": 1,
    "practice": "Consulte a sala da turma 2A na tabela turmas.",
    "starter": "SELECT ... FROM turmas",
    "expected": "Laboratório",
    "hint": "Selecione sala e use sigla no filtro.",
    "check": null,
    "additionalSetup": ""
  },
  {
    "title": "Criar tabelas e restrições",
    "source": "Banco de Dados (Arqué, 2023), p. 98–103 e 173–178.",
    "lesson": "CREATE TABLE define a estrutura. PRIMARY KEY identifica cada registro e NOT NULL exige um valor. O tipo TEXT aceita texto no SQLite usado nesta trilha.",
    "example": "CREATE TABLE salas (id INTEGER PRIMARY KEY, nome TEXT NOT NULL);",
    "question": "Qual comando define uma tabela?",
    "options": [
      "CREATE TABLE",
      "INSERT INTO",
      "SELECT"
    ],
    "answer": 0,
    "quiz": "Qual restrição impede um nome nulo?",
    "quizOptions": [
      "ORDER BY",
      "NOT NULL",
      "DEFAULT NULL"
    ],
    "quizAnswer": 1,
    "practice": "Crie livros com id INTEGER PRIMARY KEY e titulo TEXT NOT NULL, nessa ordem. O verificador consulta a estrutura criada.",
    "starter": "CREATE TABLE livros (\n  -- defina as colunas\n);",
    "expected": "id | INTEGER | 1 | 0\ntitulo | TEXT | 0 | 1",
    "hint": "Use o exemplo da tabela salas como modelo.",
    "check": "SELECT name,upper(type),pk,\"notnull\" FROM pragma_table_info('livros') ORDER BY cid",
    "additionalSetup": ""
  },
  {
    "title": "Inserir e atualizar registros",
    "source": "Banco de Dados (Arqué, 2023), p. 111–117 e 178–180.",
    "lesson": "INSERT registra uma nova linha. UPDATE altera linhas existentes. Uma condição pela chave primária permite corrigir apenas a matrícula desejada.",
    "example": "UPDATE alunos SET nome = 'Ana' WHERE id = 1;",
    "question": "Qual comando acrescenta uma matrícula?",
    "options": [
      "UPDATE",
      "INSERT",
      "SELECT"
    ],
    "answer": 1,
    "quiz": "O que ocorre com UPDATE sem WHERE?",
    "quizOptions": [
      "Altera todas as linhas da tabela",
      "Altera apenas a primeira",
      "Cria uma tabela"
    ],
    "quizAnswer": 0,
    "practice": "Insira a matrícula 4 de Ivo na turma 1A. Em seguida, transfira apenas Rui (id 2) para 2A. O verificador lê os registros finais.",
    "starter": "-- INSERT ...;\n-- UPDATE ...;",
    "expected": "1 | Lia | 2A\n2 | Rui | 2A\n3 | Bia | 2A\n4 | Ivo | 1A",
    "hint": "Indique as colunas no INSERT. Use WHERE id = 2 no UPDATE.",
    "check": "SELECT id,nome,turma FROM alunos ORDER BY id",
    "additionalSetup": ""
  },
  {
    "title": "Consultar valores ausentes",
    "source": "Banco de Dados (Arqué, 2023), p. 119–124.",
    "lesson": "NULL indica ausência de valor. Para localizar cadastros sem e-mail, use IS NULL. Uma string vazia é um valor de texto e pode exigir outro critério.",
    "example": "SELECT id FROM alunos WHERE email IS NOT NULL;",
    "question": "Qual condição encontra e-mails ausentes?",
    "options": [
      "email = NULL",
      "email IS NULL",
      "email = 0"
    ],
    "answer": 1,
    "quiz": "O que COUNT(email) conta?",
    "quizOptions": [
      "Todas as linhas",
      "Apenas valores NULL",
      "Valores de email não nulos"
    ],
    "quizAnswer": 2,
    "practice": "Liste em ordem alfabética os nomes de quem ainda não informou e-mail.",
    "starter": "SELECT nome FROM alunos",
    "expected": "Bia\nLia",
    "hint": "Combine IS NULL com ORDER BY nome.",
    "check": null,
    "additionalSetup": ""
  },
  {
    "title": "Relacionar tabelas com JOIN",
    "source": "Banco de Dados (Arqué, 2023), p. 125–135.",
    "lesson": "JOIN relaciona linhas por uma condição. Para descobrir a sala de cada estudante, ligue alunos.turma a turmas.sigla. Os apelidos a e t deixam clara a origem de cada coluna.",
    "example": "FROM alunos AS a JOIN turmas AS t ON a.turma = t.sigla",
    "question": "Qual par liga as duas tabelas?",
    "options": [
      "a.nome e t.sala",
      "a.id e t.sala",
      "a.turma e t.sigla"
    ],
    "answer": 2,
    "quiz": "Qual coluna contém a sala?",
    "quizOptions": [
      "t.sala",
      "a.turma",
      "a.nome"
    ],
    "quizAnswer": 0,
    "practice": "Liste nome e sala de cada estudante, em ordem de matrícula.",
    "starter": "SELECT a.nome, t.sala\nFROM alunos AS a",
    "expected": "Lia | Laboratório\nRui | Biblioteca\nBia | Laboratório",
    "hint": "Use ON para expressar a ligação e ORDER BY a.id para ordenar.",
    "check": null,
    "additionalSetup": ""
  },
  {
    "title": "Projeto final da secretaria",
    "source": "Banco de Dados (Arqué, 2023), p. 136–146 e 186–195.",
    "lesson": "A secretaria precisa saber quantos alunos há em cada turma. GROUP BY reúne matrículas por turma. COUNT conta as matrículas do grupo. LEFT JOIN permite incluir até turmas sem alunos ao começar pela tabela turmas.",
    "example": "SELECT turma, COUNT(id) FROM alunos GROUP BY turma;",
    "question": "Qual cláusula cria um grupo por sigla?",
    "options": [
      "ORDER BY",
      "GROUP BY",
      "WHERE"
    ],
    "answer": 1,
    "quiz": "Após LEFT JOIN, qual expressão conta zero para uma turma vazia?",
    "quizOptions": [
      "COUNT(*)",
      "COUNT(t.sigla)",
      "COUNT(a.id)"
    ],
    "quizAnswer": 2,
    "practice": "Há também uma turma 3A sem alunos. Gere o relatório com sigla e quantidade, incluindo turmas vazias e ordenando por sigla.",
    "starter": "SELECT t.sigla, COUNT(a.id)\nFROM turmas AS t",
    "expected": "1A | 1\n2A | 2\n3A | 0",
    "hint": "Comece por turmas. Use LEFT JOIN, agrupe e ordene pela sigla.",
    "check": null,
    "additionalSetup": "INSERT INTO turmas VALUES('3A','Sala 3');"
  }
];
