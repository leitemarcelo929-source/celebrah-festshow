import { useState } from "react";

const sections = [
  { id: "overview", label: "Visão geral", icon: "⌂" },
  { id: "clients", label: "Clientes", icon: "♙" },
  { id: "events", label: "Eventos", icon: "◇" },
  { id: "orders", label: "Pedidos", icon: "▤" },
  { id: "catalog", label: "Catálogo", icon: "▦" },
  { id: "team", label: "Equipe", icon: "♧" }
] as const;

type SectionId = (typeof sections)[number]["id"];

const sectionCopy: Record<SectionId, { title: string; description: string }> = {
  overview: { title: "Visão geral", description: "Acompanhe a operação da CELEBRAH em um só lugar." },
  clients: { title: "Clientes", description: "Organização dos contratantes e seus contatos." },
  events: { title: "Eventos", description: "Planejamento das festas e eventos dos clientes." },
  orders: { title: "Pedidos", description: "Controle interno de pedidos e serviços contratados." },
  catalog: { title: "Catálogo", description: "Pacotes e adicionais aprovados para comercialização." },
  team: { title: "Equipe", description: "Acessos e responsabilidades da equipe." }
};

function EmptyState({ title, detail }: { title: string; detail: string }) {
  return (
    <div className="empty-state">
      <div className="empty-icon" aria-hidden="true">✧</div>
      <h3>{title}</h3>
      <p>{detail}</p>
      <span className="status-note">Nenhum dado real conectado</span>
    </div>
  );
}

export default function App() {
  const [active, setActive] = useState<SectionId>("overview");
  const [menuOpen, setMenuOpen] = useState(false);
  const current = sectionCopy[active];

  return (
    <div className="app-shell">
      <aside className={`sidebar ${menuOpen ? "sidebar-open" : ""}`}>
        <a className="brand" href="#inicio" aria-label="CELEBRAH início" onClick={() => setActive("overview")}>
          <span className="brand-mark">C</span>
          <span><strong>CELEBRAH</strong><small>FESTSHOW</small></span>
        </a>
        <div className="workspace-label">AMBIENTE DE TRABALHO</div>
        <div className="workspace-switcher">
          <span className="workspace-avatar">C</span>
          <span><strong>CELEBRAH FESTSHOW</strong><small>Empresa principal</small></span>
          <span className="chevron">⌄</span>
        </div>
        <nav aria-label="Navegação principal">
          <span className="nav-heading">GESTÃO</span>
          {sections.map((section) => (
            <button
              className={`nav-item ${active === section.id ? "active" : ""}`}
              key={section.id}
              onClick={() => { setActive(section.id); setMenuOpen(false); }}
              aria-current={active === section.id ? "page" : undefined}
            >
              <span className="nav-icon" aria-hidden="true">{section.icon}</span>
              {section.label}
            </button>
          ))}
        </nav>
        <div className="sidebar-bottom">
          <div className="help-card">
            <span className="help-star">✦</span>
            <strong>Feito para celebrar.</strong>
            <p>Estamos construindo uma empresa para durar, não apenas para começar.</p>
          </div>
          <div className="profile-row">
            <div className="profile-avatar">CF</div>
            <div><strong>Conta administrativa</strong><small>Prévia visual</small></div>
          </div>
        </div>
      </aside>

      <main className="main-area">
        <header className="topbar">
          <button className="mobile-menu" onClick={() => setMenuOpen(!menuOpen)} aria-label="Abrir menu">☰</button>
          <div className="breadcrumb">CELEBRAH <span>/</span> {current.title}</div>
          <div className="topbar-right">
            <span className="environment-pill"><i /> AMBIENTE DE TESTE</span>
            <div className="top-avatar">CF</div>
          </div>
        </header>

        <section className="page-content">
          <div className="welcome-row">
            <div>
              <div className="eyebrow">PAINEL ADMINISTRATIVO</div>
              <h1>{active === "overview" ? "Bem-vindo à CELEBRAH" : current.title}</h1>
              <p className="page-description">{current.description}</p>
            </div>
            <span className="date-chip">FASE DE CONSTRUÇÃO</span>
          </div>

          <div className="development-banner" role="status">
            <span className="banner-icon">ⓘ</span>
            <div><strong>Prévia de desenvolvimento</strong><p>Esta tela ainda não está ligada a contas, banco de dados ou cadastro de clientes. Nenhuma ação comercial pode ser realizada por aqui.</p></div>
          </div>

          {active === "overview" ? (
            <>
              <div className="section-heading"><div><h2>Resumo da operação</h2><p>Os indicadores aparecerão quando os dados reais estiverem conectados.</p></div></div>
              <div className="metric-grid">
                {[
                  ["Clientes", "—", "Cadastros ativos"],
                  ["Eventos", "—", "Em preparação"],
                  ["Pedidos", "—", "Aguardando análise"],
                  ["Tarefas", "—", "Pendências da equipe"]
                ].map(([label, value, caption]) => (
                  <article className="metric-card" key={label}>
                    <span>{label}</span><strong>{value}</strong><small>{caption}</small>
                  </article>
                ))}
              </div>
              <div className="content-grid">
                <section className="panel-card">
                  <div className="panel-title"><div><h2>Próximos eventos</h2><p>Agenda de produção</p></div><span className="subtle-tag">SEM DADOS</span></div>
                  <EmptyState title="Sua agenda começa aqui" detail="Quando os eventos forem cadastrados, eles aparecerão nesta área." />
                </section>
                <section className="panel-card">
                  <div className="panel-title"><div><h2>Atividade recente</h2><p>Movimentações da empresa</p></div></div>
                  <EmptyState title="Tudo pronto para começar" detail="As atividades reais serão registradas e exibidas aqui." />
                </section>
              </div>
            </>
          ) : (
            <section className="panel-card section-panel">
              <div className="panel-title"><div><h2>{current.title}</h2><p>{current.description}</p></div><span className="subtle-tag">EM CONSTRUÇÃO</span></div>
              <EmptyState title="Módulo ainda não conectado" detail="Esta área foi reservada no painel. O cadastro e as operações serão habilitados depois da autenticação e das permissões seguras." />
            </section>
          )}

          <footer className="page-footer"><span>CELEBRAH FESTSHOW</span><span>Construindo com segurança, etapa por etapa.</span></footer>
        </section>
      </main>
    </div>
  );
}
