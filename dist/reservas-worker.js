// SQLite runs in a disposable worker. All records are fictional.
self.onmessage = async ({data}) => {
  try {
    importScripts('https://cdn.jsdelivr.net/npm/sql.js@1.17.0/dist/sql-asm.js');
    const SQL = await initSqlJs();
    const db = new SQL.Database();
    db.run('CREATE TABLE reservas(espaco TEXT, dia TEXT, status TEXT)');
    for (const row of data.rows) db.run('INSERT INTO reservas VALUES(?,?,?)', row);
    db.run('PRAGMA query_only=ON');
    const results = db.exec(data.query);
    const last = results.at(-1);
    if (!last) throw new Error('Use SELECT para obter uma tabela.');
    self.postMessage({value:[last.columns,...last.values].map(row=>row.join(' | ')).join('\n')});
  } catch (error) { self.postMessage({error:error.message}); }
};
