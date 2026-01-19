import Surreal from 'surrealdb';

// ============================================
// SurrealDB Client for Compliance Hypergraph
// ============================================

class ComplianceHypergraph {
  constructor() {
    this.db = new Surreal();
  }

  async connect(url = 'http://127.0.0.1:8000/rpc') {
    await this.db.connect(url);
    await this.db.use({ namespace: 'compliance', database: 'broker_dealer' });
    return this;
  }

  async close() {
    await this.db.close();
  }

  // ==========================================
  // Core Queries
  // ==========================================

  /**
   * Get all obligations that involve a specific regulatory framework
   */
  async getObligationsByFramework(frameworkId) {
    const query = `
      SELECT 
        id,
        title,
        description,
        order,
        obligation_type,
        frequency,
        responsible_party,
        citations.*.rule_id AS citation_rules,
        concepts.*.name AS concept_names
      FROM obligation
      WHERE citations[*].framework CONTAINS type::thing('framework', $framework)
      ORDER BY order ASC
    `;
    const [result] = await this.db.query(query, { framework: frameworkId });
    return result;
  }

  /**
   * Find all obligations related to a concept (hypergraph traversal)
   */
  async getObligationsByConcept(conceptName) {
    const query = `
      SELECT 
        id,
        title,
        description,
        order,
        obligation_type,
        citations.*.rule_id AS source_rules,
        concepts.*.name AS linked_concepts
      FROM obligation
      WHERE concepts[*].name CONTAINS $concept
      ORDER BY order DESC
    `;
    const [result] = await this.db.query(query, { concept: conceptName });
    return result;
  }

  /**
   * Impact analysis: What obligations are affected if a citation changes?
   */
  async getCitationImpact(ruleId) {
    const query = `
      -- Find direct obligations
      LET $direct = (
        SELECT 
          id,
          title,
          order,
          'direct' AS impact_type
        FROM obligation
        WHERE citations[*].rule_id CONTAINS $rule
      );

      -- Find higher-order obligations through parent_obligations
      LET $indirect = (
        SELECT 
          id,
          title,
          order,
          'indirect' AS impact_type
        FROM obligation
        WHERE parent_obligations[*] INSIDE $direct[*].id
      );

      -- Find controls implementing affected obligations
      LET $controls = (
        SELECT 
          control_id,
          title,
          system,
          owner
        FROM control
        WHERE obligations[*] INSIDE array::concat($direct[*].id, $indirect[*].id)
      );

      RETURN {
        rule: $rule,
        direct_obligations: $direct,
        indirect_obligations: $indirect,
        affected_controls: $controls
      };
    `;
    const [result] = await this.db.query(query, { rule: ruleId });
    return result;
  }

  /**
   * Get the full provenance chain for an obligation
   */
  async getObligationProvenance(obligationId) {
    const query = `
      -- Recursive traversal of parent obligations and citations
      SELECT 
        id,
        title,
        order,
        citations.{
          rule_id,
          title,
          framework.name AS framework
        } AS source_citations,
        parent_obligations.{
          id,
          title,
          order
        } AS parent_obligations
      FROM type::thing('obligation', $id)
      FETCH citations, citations.framework, parent_obligations
    `;
    const [result] = await this.db.query(query, { id: obligationId });
    return result;
  }

  /**
   * Get obligations by type and frequency
   */
  async getObligationsByTypeAndFrequency(type, frequency) {
    const query = `
      SELECT 
        id,
        title,
        description,
        responsible_party,
        citations.*.rule_id AS rules,
        concepts.*.name AS concepts
      FROM obligation
      WHERE obligation_type = $type
        AND frequency = $frequency
      ORDER BY title ASC
    `;
    const [result] = await this.db.query(query, { type, frequency });
    return result;
  }

  /**
   * Get all controls for a responsible party
   */
  async getControlsByOwner(owner) {
    const query = `
      SELECT 
        control_id,
        title,
        description,
        system,
        test_frequency,
        obligations.{
          id,
          title,
          obligation_type
        } AS satisfies_obligations
      FROM control
      WHERE owner = $owner
      FETCH obligations
    `;
    const [result] = await this.db.query(query, { owner });
    return result;
  }

  /**
   * Cross-framework analysis: Find obligations that span multiple frameworks
   */
  async getCrossFrameworkObligations() {
    const query = `
      SELECT 
        id,
        title,
        order,
        array::distinct(citations[*].framework.name) AS frameworks,
        array::len(array::distinct(citations[*].framework.name)) AS framework_count,
        citations.*.rule_id AS rules
      FROM obligation
      WHERE array::len(array::distinct(citations[*].framework.name)) > 1
      ORDER BY framework_count DESC
      FETCH citations.framework
    `;
    const [result] = await this.db.query(query);
    return result;
  }

  /**
   * Find gaps: Concepts without sufficient control coverage
   */
  async findControlGaps() {
    const query = `
      -- Get all concepts referenced in obligations
      LET $obligation_concepts = (
        SELECT 
          concepts.*.name AS concept_names,
          id AS obligation_id
        FROM obligation
      );

      -- Get concepts covered by controls
      LET $controlled_concepts = (
        SELECT 
          obligations[*].concepts[*].name AS concept_names
        FROM control
      );

      -- Find concepts in obligations but not adequately controlled
      RETURN {
        all_obligation_concepts: array::distinct(array::flatten($obligation_concepts[*].concept_names)),
        controlled_concepts: array::distinct(array::flatten($controlled_concepts[*].concept_names))
      };
    `;
    const [result] = await this.db.query(query);
    return result;
  }

  /**
   * Get the hypergraph neighborhood for an obligation
   * Returns connected obligations through shared citations or concepts
   */
  async getObligationNeighborhood(obligationId, hops = 1) {
    const query = `
      LET $start = type::thing('obligation', $id);
      
      -- Get the starting obligation's citations and concepts
      LET $start_data = (SELECT citations, concepts FROM $start);
      
      -- Find obligations sharing citations
      LET $by_citation = (
        SELECT id, title, order, 'shared_citation' AS connection_type
        FROM obligation
        WHERE id != $start
          AND citations ANYINSIDE $start_data[0].citations
      );
      
      -- Find obligations sharing concepts
      LET $by_concept = (
        SELECT id, title, order, 'shared_concept' AS connection_type
        FROM obligation
        WHERE id != $start
          AND concepts ANYINSIDE $start_data[0].concepts
      );
      
      -- Find parent/child relationships
      LET $by_hierarchy = (
        SELECT id, title, order, 'hierarchy' AS connection_type
        FROM obligation
        WHERE parent_obligations CONTAINS $start
           OR id INSIDE (SELECT parent_obligations FROM $start)[0].parent_obligations
      );
      
      RETURN {
        center: $start,
        neighbors: array::distinct(array::concat(
          array::concat($by_citation, $by_concept),
          $by_hierarchy
        ))
      };
    `;
    const [result] = await this.db.query(query, { id: obligationId });
    return result;
  }

  /**
   * Regulatory examination support: Get all documentation for a topic
   */
  async getExaminationPackage(topic) {
    const query = `
      -- Find relevant citations
      LET $citations = (
        SELECT * FROM citation WHERE $topic INSIDE topics
      );
      
      -- Find obligations referencing those citations
      LET $obligations = (
        SELECT * FROM obligation
        WHERE citations ANYINSIDE $citations[*].id
      );
      
      -- Find controls implementing those obligations
      LET $controls = (
        SELECT * FROM control
        WHERE obligations ANYINSIDE $obligations[*].id
      );
      
      RETURN {
        topic: $topic,
        regulatory_basis: $citations,
        obligations: $obligations,
        controls: $controls
      };
    `;
    const [result] = await this.db.query(query, { topic });
    return result;
  }

  // ==========================================
  // Embedding-based Queries (for RAG)
  // ==========================================

  /**
   * Semantic search over obligations using embeddings
   * Requires embeddings to be populated
   */
  async semanticSearch(queryEmbedding, limit = 5, minOrder = 1) {
    const query = `
      SELECT 
        id,
        title,
        description,
        order,
        vector::similarity::cosine(embedding, $embedding) AS score
      FROM obligation
      WHERE embedding != NONE
        AND order >= $min_order
      ORDER BY score DESC
      LIMIT $limit
    `;
    const [result] = await this.db.query(query, {
      embedding: queryEmbedding,
      limit,
      min_order: minOrder
    });
    return result;
  }

  // ==========================================
  // Mutation Helpers
  // ==========================================

  /**
   * Create a new composed obligation from existing citations
   */
  async composeObligation({ title, description, citationIds, conceptIds, parentObligationIds = [], type, frequency, owner }) {
    const citations = citationIds.map(id => `citation:${id}`);
    const concepts = conceptIds.map(id => `concept:${id}`);
    const parents = parentObligationIds.map(id => `obligation:${id}`);
    
    const maxParentOrder = parentObligationIds.length > 0
      ? await this.getMaxOrder(parentObligationIds)
      : 1;

    const query = `
      CREATE obligation SET
        title = $title,
        description = $description,
        citations = $citations,
        concepts = $concepts,
        parent_obligations = $parents,
        order = $order,
        obligation_type = $type,
        frequency = $frequency,
        responsible_party = $owner
    `;
    
    const [result] = await this.db.query(query, {
      title,
      description,
      citations,
      concepts,
      parents,
      order: maxParentOrder + 1,
      type,
      frequency,
      owner
    });
    
    return result;
  }

  async getMaxOrder(obligationIds) {
    const query = `
      SELECT math::max(order) AS max_order
      FROM obligation
      WHERE id INSIDE $ids
    `;
    const [result] = await this.db.query(query, {
      ids: obligationIds.map(id => `obligation:${id}`)
    });
    return result[0]?.max_order || 1;
  }

  /**
   * Log a change for audit trail
   */
  async logChange(targetId, changeType, reason, changedBy) {
    const query = `
      CREATE change_log SET
        target = $target,
        change_type = $change_type,
        reason = $reason,
        changed_by = $changed_by
    `;
    await this.db.query(query, {
      target: targetId,
      change_type: changeType,
      reason,
      changed_by: changedBy
    });
  }
}

// ============================================
// Example Usage
// ============================================

async function main() {
  const graph = new ComplianceHypergraph();
  await graph.connect();

  console.log('=== Cross-Framework Obligations ===');
  const crossFramework = await graph.getCrossFrameworkObligations();
  console.log(JSON.stringify(crossFramework, null, 2));

  console.log('\n=== Impact Analysis: SEC 15c3-1 Change ===');
  const impact = await graph.getCitationImpact('SEC Rule 15c3-1');
  console.log(JSON.stringify(impact, null, 2));

  console.log('\n=== Obligations by Concept: Transaction Monitoring ===');
  const monitoring = await graph.getObligationsByConcept('Transaction Monitoring');
  console.log(JSON.stringify(monitoring, null, 2));

  console.log('\n=== Daily Monitoring Obligations ===');
  const daily = await graph.getObligationsByTypeAndFrequency('monitoring', 'daily');
  console.log(JSON.stringify(daily, null, 2));

  console.log('\n=== Examination Package: AML ===');
  const examPackage = await graph.getExaminationPackage('aml-program');
  console.log(JSON.stringify(examPackage, null, 2));

  await graph.close();
}

export { ComplianceHypergraph };
export default main;
