import Surreal from 'surrealdb';
import express from 'express';
import { fileURLToPath } from 'url';
import { dirname, join } from 'path';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

const app = express();
const PORT = process.env.PORT || 1234;
const SURREAL_URL = process.env.SURREAL_URL || 'http://127.0.0.1:8000/rpc';
const SURREAL_USER = process.env.SURREAL_USER || 'root';
const SURREAL_PASS = process.env.SURREAL_PASS || 'root';

// Serve static files
app.use(express.static(join(__dirname, 'public')));

// SurrealDB connection
async function getHypergraphData() {
  const db = new Surreal();

  try {
    await db.connect(SURREAL_URL);
    await db.signin({ username: SURREAL_USER, password: SURREAL_PASS });
    await db.use({ namespace: 'compliance', database: 'broker_dealer' });

    // Fetch all entities based on the new schema
    const [frameworks] = await db.query('SELECT * FROM framework');
    const [obligations] = await db.query('SELECT * FROM obligation');
    const [controls] = await db.query('SELECT * FROM control');
    const [evidence] = await db.query('SELECT * FROM evidence');
    const [risks] = await db.query('SELECT * FROM risk');
    const [mappings] = await db.query('SELECT * FROM compliance_mapping');

    await db.close();

    // Transform data for D3 hypergraph visualization
    const nodes = [];
    const links = [];
    const nodeMap = new Map();

    // Helper to normalize record IDs (handle both string and RecordId objects)
    const normalizeId = (ref) => {
      if (!ref) return null;
      if (typeof ref === 'string') return ref;
      if (ref.id) return String(ref.id);
      if (ref.tb && ref.id) return `${ref.tb}:${ref.id}`;
      return String(ref);
    };

    // Add framework nodes
    frameworks.forEach(f => {
      const id = normalizeId(f.id);
      nodes.push({
        id,
        label: f.short_name || f.name || id.split(':')[1],
        type: 'framework',
        data: f
      });
      nodeMap.set(id, true);
    });

    // Add obligation nodes
    obligations.forEach(o => {
      const id = normalizeId(o.id);
      nodes.push({
        id,
        label: o.identifier || o.title || id.split(':')[1],
        type: 'obligation',
        criticality: o.criticality,
        category: o.category,
        data: o
      });
      nodeMap.set(id, true);
    });

    // Add control nodes
    controls.forEach(c => {
      const id = normalizeId(c.id);
      nodes.push({
        id,
        label: c.identifier || c.title || id.split(':')[1],
        type: 'control',
        controlType: c.control_type,
        automation: c.automation,
        status: c.status,
        data: c
      });
      nodeMap.set(id, true);
    });

    // Add evidence nodes
    evidence.forEach(e => {
      const id = normalizeId(e.id);
      nodes.push({
        id,
        label: e.identifier || e.title || id.split(':')[1],
        type: 'evidence',
        evidenceType: e.evidence_type,
        data: e
      });
      nodeMap.set(id, true);
    });

    // Add risk nodes
    risks.forEach(r => {
      const id = normalizeId(r.id);
      nodes.push({
        id,
        label: r.identifier || r.title || id.split(':')[1],
        type: 'risk',
        category: r.category,
        inherentLikelihood: r.inherent_likelihood,
        inherentImpact: r.inherent_impact,
        data: r
      });
      nodeMap.set(id, true);
    });

    // Now create obligation-to-framework links
    obligations.forEach(o => {
      const oblId = normalizeId(o.id);
      if (o.framework) {
        const fwId = normalizeId(o.framework);
        if (nodeMap.has(fwId)) {
          links.push([oblId, fwId]);
        }
      }
    });

    // Process compliance_mapping hyperedges
    mappings.forEach((m, idx) => {
      const mappingId = normalizeId(m.id);

      // Add the mapping itself as a node (hyperedge connector)
      nodes.push({
        id: mappingId,
        label: m.identifier || m.title || `Mapping ${idx + 1}`,
        type: 'mapping',
        status: m.status,
        effectiveness: m.effectiveness,
        data: m
      });
      nodeMap.set(mappingId, true);

      // Connect controls to mapping
      if (m.controls && Array.isArray(m.controls)) {
        m.controls.forEach(ctrl => {
          const ctrlId = normalizeId(ctrl);
          if (ctrlId && nodeMap.has(ctrlId)) {
            links.push([mappingId, ctrlId]);
          }
        });
      }

      // Connect obligations to mapping
      if (m.obligations && Array.isArray(m.obligations)) {
        m.obligations.forEach(obl => {
          const oblId = normalizeId(obl);
          if (oblId && nodeMap.has(oblId)) {
            links.push([mappingId, oblId]);
          }
        });
      }

      // Connect frameworks to mapping
      if (m.frameworks && Array.isArray(m.frameworks)) {
        m.frameworks.forEach(fw => {
          const fwId = normalizeId(fw);
          if (fwId && nodeMap.has(fwId)) {
            links.push([mappingId, fwId]);
          }
        });
      }

      // Connect evidence to mapping
      if (m.evidence && Array.isArray(m.evidence)) {
        m.evidence.forEach(ev => {
          const evId = normalizeId(ev);
          if (evId && nodeMap.has(evId)) {
            links.push([mappingId, evId]);
          }
        });
      }

      // Connect risks to mapping
      if (m.risks && Array.isArray(m.risks)) {
        m.risks.forEach(risk => {
          const riskId = normalizeId(risk);
          if (riskId && nodeMap.has(riskId)) {
            links.push([mappingId, riskId]);
          }
        });
      }
    });

    return {
      nodes,
      links,
      stats: {
        frameworks: frameworks.length,
        obligations: obligations.length,
        controls: controls.length,
        evidence: evidence.length,
        risks: risks.length,
        mappings: mappings.length,
        totalEdges: links.length
      }
    };
  } catch (error) {
    console.error('Database error:', error);
    throw error;
  }
}

// API endpoint for hypergraph data
app.get('/api/hypergraph', async (req, res) => {
  try {
    const data = await getHypergraphData();
    res.json(data);
  } catch (error) {
    res.status(500).json({
      error: 'Failed to fetch hypergraph data',
      message: error.message,
      hint: `Ensure SurrealDB is running on ${SURREAL_URL.replace('/rpc', '')}`
    });
  }
});

// API endpoint for filtered view by framework
app.get('/api/hypergraph/framework/:id', async (req, res) => {
  const db = new Surreal();

  try {
    await db.connect(SURREAL_URL);
    await db.signin({ username: SURREAL_USER, password: SURREAL_PASS });
    await db.use({ namespace: 'compliance', database: 'broker_dealer' });

    const frameworkId = req.params.id;

    const [obligations] = await db.query(`
      SELECT *
      FROM obligation
      WHERE framework = type::thing('framework', $framework)
    `, { framework: frameworkId });

    const [mappings] = await db.query(`
      SELECT *
      FROM compliance_mapping
      WHERE frameworks CONTAINS type::thing('framework', $framework)
    `, { framework: frameworkId });

    await db.close();
    res.json({ obligations, mappings });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// API endpoint for compliance status summary
app.get('/api/compliance/status', async (req, res) => {
  const db = new Surreal();

  try {
    await db.connect(SURREAL_URL);
    await db.signin({ username: SURREAL_USER, password: SURREAL_PASS });
    await db.use({ namespace: 'compliance', database: 'broker_dealer' });

    const [statusCounts] = await db.query(`
      SELECT status, count() AS count
      FROM compliance_mapping
      GROUP BY status
    `);

    const [effectivenessCounts] = await db.query(`
      SELECT effectiveness, count() AS count
      FROM compliance_mapping
      GROUP BY effectiveness
    `);

    await db.close();
    res.json({ statusCounts, effectivenessCounts });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Start server
app.listen(PORT, () => {
  console.log(`
╔════════════════════════════════════════════════════════════╗
║           Compliance Hypergraph Visualization              ║
╠════════════════════════════════════════════════════════════╣
║  Server running at: http://localhost:${PORT}                  ║
║  API endpoint:      http://localhost:${PORT}/api/hypergraph   ║
╠════════════════════════════════════════════════════════════╣
║  SurrealDB URL: ${SURREAL_URL.padEnd(40)}║
╚════════════════════════════════════════════════════════════╝
  `);
});
