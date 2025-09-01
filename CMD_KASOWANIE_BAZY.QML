w powershelu 



python --% -c "import sqlite3; con=sqlite3.connect('appdata.db'); cur=con.cursor(); cur.execute('DELETE FROM kv WHERE key=? OR key LIKE ?', ('alert_monitor','alert_region_%')); cur.execute('DELETE FROM window_geometry'); con.commit(); con.close()"

