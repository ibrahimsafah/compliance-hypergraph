-- ============================================
-- Practical Compliance Queries
-- Run these in Surrealist or via CLI
-- ============================================

-- ==========================================
-- 1. REGULATORY EXAMINATION QUERIES
-- ==========================================

-- Q1: "Show me everything related to AML compliance"
-- Returns citations, obligations, and controls for AML
SELECT 
  id,
  title,
  description,
  order,
  obligation_type,
  citations.*.rule_id AS regulatory_basis,
  concepts.*.name AS key_concepts
FROM obligation
WHERE 
  concepts[*].name CONTAINSANY ['Transaction Monitoring', 'Suspicious Activity', 'Sanctions Screening']
  OR citations[*].framework = framework:bsa
ORDER BY order DESC;


-- Q2: "What are our daily monitoring requirements?"
SELECT 
  title,
  description,
  responsible_party,
  citations.*.rule_id AS rules
FROM obligation
WHERE frequency = 'daily'
  AND obligation_type = 'monitoring';


-- Q3: "Show me the regulatory basis for our net capital procedures"
SELECT 
  o.title AS obligation,
  o.description,
  c.rule_id,
  c.title AS citation_title,
  c.text AS regulatory_text,
  c.framework.name AS framework
FROM obligation AS o
SPLIT o.citations AS c
WHERE o.concepts[*].name CONTAINS 'Net Capital';


-- ==========================================
-- 2. IMPACT ANALYSIS QUERIES
-- ==========================================

-- Q4: "If FINRA Rule 4110 changes, what's impacted?"
LET $target_rule = 'FINRA Rule 4110';

-- Direct impacts
LET $direct = (
  SELECT id, title, order, obligation_type
  FROM obligation
  WHERE citations[*].rule_id CONTAINS $target_rule
);

-- Indirect impacts (through parent obligations)
LET $indirect = (
  SELECT id, title, order, obligation_type
  FROM obligation
  WHERE parent_obligations[*].id INSIDE $direct[*].id
);

-- Affected controls
LET $controls = (
  SELECT control_id, title, system, owner
  FROM control
  WHERE obligations[*].id INSIDE array::concat($direct[*].id, $indirect[*].id)
);

RETURN {
  rule_changed: $target_rule,
  direct_obligation_impact: $direct,
  indirect_obligation_impact: $indirect,
  controls_requiring_review: $controls,
  total_impact_count: array::len($direct) + array::len($indirect) + array::len($controls)
};


-- Q5: "What obligations span multiple regulatory frameworks?"
SELECT 
  title,
  order,
  citations.*.framework.name AS frameworks,
  citations.*.rule_id AS rules,
  concepts.*.name AS concepts
FROM obligation
FETCH citations.framework
WHERE array::len(array::distinct(citations[*].framework)) > 1;


-- ==========================================
-- 3. CONTROL COVERAGE QUERIES
-- ==========================================

-- Q6: "Show me control coverage for each obligation"
SELECT 
  o.id AS obligation_id,
  o.title AS obligation,
  o.order,
  count(c) AS control_count,
  array::group(c.control_id) AS controls,
  array::group(c.system) AS implementing_systems
FROM obligation AS o
LEFT JOIN control AS c ON o.id INSIDE c.obligations
GROUP BY o.id, o.title, o.order
ORDER BY control_count ASC;


-- Q7: "Find obligations without control coverage (gaps)"
SELECT 
  id,
  title,
  order,
  obligation_type,
  responsible_party
FROM obligation
WHERE id NOT INSIDE (
  SELECT obligations[*].id FROM control
  FLATTEN
);


-- Q8: "Controls owned by Compliance team"
SELECT 
  control_id,
  title,
  system,
  test_frequency,
  obligations.*.title AS satisfies
FROM control
WHERE owner = 'Compliance'
FETCH obligations;


-- ==========================================
-- 4. HYPERGRAPH TRAVERSAL QUERIES
-- ==========================================

-- Q9: "Find connected obligations through shared concepts"
-- Starting from capital_monitoring, find neighbors
LET $start = obligation:capital_monitoring;
LET $start_concepts = (SELECT concepts FROM $start)[0].concepts;
LET $start_citations = (SELECT citations FROM $start)[0].citations;

SELECT 
  id,
  title,
  order,
  CASE 
    WHEN concepts ANYINSIDE $start_concepts THEN 'shared_concept'
    WHEN citations ANYINSIDE $start_citations THEN 'shared_citation'
    ELSE 'other'
  END AS connection_type,
  array::intersect(concepts, $start_concepts)[*].name AS shared_concepts,
  array::intersect(citations, $start_citations)[*].rule_id AS shared_citations
FROM obligation
WHERE id != $start
  AND (concepts ANYINSIDE $start_concepts OR citations ANYINSIDE $start_citations);


-- Q10: "Full provenance chain for a higher-order obligation"
-- Traces back from composed obligation to source regulations
WITH RECURSIVE provenance AS (
  -- Base: start with the target obligation
  SELECT 
    id,
    title,
    order,
    parent_obligations,
    citations,
    0 AS depth
  FROM obligation:customer_lifecycle
  
  UNION ALL
  
  -- Recursive: get parents
  SELECT 
    o.id,
    o.title,
    o.order,
    o.parent_obligations,
    o.citations,
    p.depth + 1 AS depth
  FROM obligation AS o
  JOIN provenance AS p ON o.id INSIDE p.parent_obligations
  WHERE p.depth < 5
)
SELECT 
  id,
  title,
  order,
  depth,
  citations.*.rule_id AS source_rules
FROM provenance
ORDER BY depth ASC;

-- Simpler version without recursive CTE:
SELECT 
  id,
  title,
  order,
  parent_obligations.*.title AS derives_from,
  citations.*.rule_id AS source_rules,
  citations.*.framework.name AS frameworks
FROM obligation
WHERE order >= 2
ORDER BY order DESC
FETCH parent_obligations, citations.framework;


-- ==========================================
-- 5. CONCEPT-CENTRIC QUERIES
-- ==========================================

-- Q11: "All regulatory touchpoints for Customer Onboarding"
SELECT 
  c.rule_id,
  c.title AS citation,
  c.framework.name AS framework,
  o.title AS obligation,
  o.obligation_type,
  ctrl.control_id,
  ctrl.system AS implementing_system
FROM concept
WHERE name = 'Customer Onboarding'
LET $concept_id = id
-- This is a complex join, showing the hypergraph structure
PARALLEL (
  SELECT * FROM obligation WHERE concepts CONTAINS $concept_id
) AS o
PARALLEL (
  SELECT * FROM citation WHERE id INSIDE o.citations
) AS c
PARALLEL (
  SELECT * FROM control WHERE obligations CONTAINS o.id
) AS ctrl;

-- Simpler approach:
SELECT 
  o.title AS obligation,
  o.order,
  o.citations.*.rule_id AS rules,
  o.citations.*.framework.name AS frameworks
FROM obligation AS o
WHERE o.concepts[*].name CONTAINS 'Customer Onboarding'
FETCH o.citations.framework;


-- Q12: "Concept co-occurrence analysis"
-- Which concepts frequently appear together in obligations?
SELECT 
  concepts[*].name AS concept_pair,
  count() AS co_occurrence
FROM obligation
WHERE array::len(concepts) >= 2
GROUP BY concepts
ORDER BY co_occurrence DESC
LIMIT 10;


-- ==========================================
-- 6. REPORTING QUERIES
-- ==========================================

-- Q13: "Compliance program summary by framework"
SELECT 
  f.name AS framework,
  count(c) AS citation_count,
  count(o) AS obligation_count
FROM framework AS f
LET $framework_id = f.id
PARALLEL (
  SELECT * FROM citation WHERE framework = $framework_id
) AS c
PARALLEL (
  SELECT * FROM obligation WHERE citations[*].framework = $framework_id
) AS o
GROUP BY f.name;

-- Simpler:
SELECT 
  framework.name,
  count() AS citations
FROM citation
GROUP BY framework
FETCH framework;


-- Q14: "Obligations by responsible party"
SELECT 
  responsible_party,
  count() AS obligation_count,
  array::group(title) AS obligations
FROM obligation
GROUP BY responsible_party
ORDER BY obligation_count DESC;


-- Q15: "Higher-order obligation composition tree"
SELECT 
  id,
  title,
  order,
  parent_obligations.*.title AS composed_from,
  array::len(citations) AS citation_count,
  array::len(concepts) AS concept_count
FROM obligation
ORDER BY order DESC, array::len(parent_obligations) DESC;
