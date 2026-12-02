<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="2.0" xpath-default-namespace="http://protege.stanford.edu/xml" xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:xalan="http://xml.apache.org/xslt" xmlns:pro="http://protege.stanford.edu/xml" xmlns:eas="http://www.enterprise-architecture.org/essential" xmlns:functx="http://www.functx.com" xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:ess="http://www.enterprise-architecture.org/essential/errorview">
    <xsl:import href="../common/core_js_functions.xsl"/>
    <xsl:include href="../common/core_doctype.xsl"/>
    <xsl:include href="../common/core_common_head_content.xsl"/>
    <xsl:include href="../common/core_header.xsl"/>
    <xsl:include href="../common/core_footer.xsl"/>
    <xsl:include href="../common/core_external_doc_ref.xsl"/>
    <xsl:include href="../common/core_api_fetcher.xsl"/>
    <xsl:include href="../common/core_handlebars_functions.xsl"/>
    <xsl:output method="html" omit-xml-declaration="yes" indent="yes"/>
    <xsl:param name="param1"/>
    <xsl:param name="viewScopeTermIds"/>
    <xsl:variable name="viewScopeTerms" select="eas:get_scoping_terms_from_string($viewScopeTermIds)"/>
    <xsl:variable name="linkClasses" select="('Enterprise_Strategic_Plan', 'Roadmap', 'Technology_Capability')"/>

    <!-- XSL Variables to query performance measures for plans -->
    <xsl:variable name="allStrategicPlans" select="/node()/simple_instance[type='Enterprise_Strategic_Plan']"/>
    <xsl:variable name="planPerfMeasureInstances" select="/node()/simple_instance[supertype='Performance_Measure'][name=$allStrategicPlans/own_slot_value[slot_reference='performance_measures']/value]"/>
    <xsl:variable name="planPerfCategories" select="/node()/simple_instance[type='Performance_Measure_Category'][name=$planPerfMeasureInstances/own_slot_value[slot_reference='pm_category']/value]"/>
    <xsl:variable name="planSQValues" select="/node()/simple_instance[supertype='Service_Quality_Value'][name=$planPerfMeasureInstances/own_slot_value[slot_reference='pm_performance_value']/value]"/>
    <xsl:variable name="planQualities" select="/node()/simple_instance[supertype='Service_Quality'][name=$planSQValues/own_slot_value[slot_reference='usage_of_service_quality']/value]"/>

    <!-- JSON-safe text escaper. Unlike eas:getSafeJSString it keeps spaces and full stops intact,
         so use it for any text that is displayed (names, labels), and keep getSafeJSString for ids only. -->
    <xsl:function name="eas:jsonText">
        <xsl:param name="theString"/>
        <xsl:variable name="s1" select="replace(string($theString), '\\', '\\\\')"/>
        <xsl:variable name="s2" select="replace($s1, '&quot;', '\\&quot;')"/>
        <xsl:variable name="s3" select="replace($s2, '&#10;', ' ')"/>
        <xsl:variable name="s4" select="replace($s3, '&#13;', ' ')"/>
        <xsl:variable name="s5" select="replace($s4, '&#9;', ' ')"/>
        <xsl:value-of select="$s5"/>
    </xsl:function>

    <xsl:template match="knowledge_base">
        <xsl:call-template name="docType"/>
        <html>
            <head>
                <xsl:call-template name="commonHeadContent"/>
                <xsl:call-template name="RenderModalReportContent">
                    <xsl:with-param name="essModalClassNames" select="$linkClasses"/>
                </xsl:call-template>
                <title>Explore UCL's Digital Strategic Plan</title>
                <style>
                    @import url('https://fonts.googleapis.com/css2?family=DM+Sans:ital,opsz,wght@0,9..40,100..1000;1,9..40,100..1000&amp;display=swap');
                    /* ===== UCL brand palette ===== */
                    /* Primary deep purple #361A54, accent #993AFF / #7d1fe0, light #F5F0FF / #EDE4FF / #DDBDFF */
                    .view-wrapper{padding:20px;max-width:1600px;margin:80px auto 0 auto;font-family:'DM Sans',sans-serif;color:#111827}
                    .view-wrapper h1{color:#361A54;margin-bottom:5px;font-weight:800}
                    .view-wrapper .subtitle{color:#6B7280;margin-bottom:20px;font-size:0.9rem}
                    .filters-bar{display:flex;gap:18px;margin-bottom:20px;flex-wrap:wrap;align-items:flex-start}
                    .filters-bar select{padding:10px 14px;border-radius:8px;border:1px solid #DDBDFF;min-width:200px;font-family:'DM Sans',sans-serif;font-size:1.1rem;background:#fff}
                    .filters-bar label{font-weight:700;margin-right:6px;color:#361A54;font-size:1.1rem}
                    .filter-group{display:flex;flex-direction:column;gap:6px}
                    /* Priority multi-select checkboxes */
                    .priority-checks{display:flex;flex-wrap:wrap;gap:8px;max-width:860px}
                    .pr-chk{display:flex;align-items:center;gap:6px;background:#fff;border:1px solid #DDBDFF;border-radius:20px;padding:6px 15px;cursor:pointer;font-weight:600;color:#361A54;font-size:1rem;user-select:none}
                    .pr-chk:hover{background:#F5F0FF}
                    .pr-chk.checked{background:#EDE4FF;border-color:#993AFF}
                    .pr-chk input{cursor:pointer;accent-color:#7d1fe0}
                    .pr-actions{font-size:0.92rem;font-weight:600;margin-top:2px}
                    .pr-actions a{color:#7d1fe0;cursor:pointer;text-decoration:underline;margin-right:12px}
                    .roadmap-container{position:relative;overflow-x:auto;margin-bottom:30px;border:1px solid #DDBDFF;border-radius:10px;padding:20px;background:#FBF9FF}
                    .timeline-header{display:flex;border-bottom:2px solid #DDBDFF;padding-bottom:8px;margin-bottom:10px;position:sticky;top:0;background:#FBF9FF;z-index:2}
                    .timeline-label{width:560px;display:flex;font-weight:700;flex-shrink:0;color:#361A54;font-size:1.1rem}
                    .timeline-label .col-ref{width:100px;flex-shrink:0}
                    .timeline-label .col-name{flex:1}
                    .plan-ref{width:100px;flex-shrink:0;font-size:14px;font-weight:600;color:#7d1fe0;padding-right:8px}
                    .pm-red{display:inline-block;width:12px;height:12px;border-radius:50%;background:#DC2626;vertical-align:middle;flex-shrink:0;border:1px solid rgba(0,0,0,0.15)}
                    .timeline-scale{flex:1;display:flex;justify-content:space-between;font-size:13px;color:#6B7280}
                    .plan-row{display:flex;align-items:center;margin-bottom:8px;min-height:46px}
                    .plan-name{width:460px;font-size:14px;font-weight:500;flex-shrink:0;padding-right:10px;line-height:1.3;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden}
                    .plan-bar-container{flex:1;position:relative;height:28px}
                    .plan-bar{position:absolute;height:24px;border-radius:5px;cursor:pointer;display:flex;align-items:center;padding:0 8px;font-size:13px;color:#fff;font-weight:500;transition:opacity 0.2s,transform 0.1s;top:2px}
                    .plan-bar:hover{opacity:0.85;transform:scaleY(1.1)}
                    .plan-bar.status-idea{background:#993AFF}
                    .plan-bar.status-discovery{background:#ed7d31}
                    .plan-bar.status-governance{background:#5B2A87}
                    .plan-bar.status-delivery{background:#12B76A}
                    .plan-bar.status-default{background:#bdc3c7}
                    /* Greyed-out unplanned plan row */
                    .plan-row.unplanned .plan-name,.plan-row.unplanned .plan-ref{color:#9CA3AF !important;font-style:italic}
                    .plan-row.unplanned{opacity:0.65}
                    .detail-panel{position:fixed;top:0;right:-500px;width:480px;max-width:94vw;height:100vh;background:#fff;box-shadow:-4px 0 24px rgba(0,0,0,0.18);z-index:1000;transition:right 0.3s ease;overflow-y:auto;padding:30px;font-family:'DM Sans',sans-serif}
                    .detail-panel.open{right:0}
                    .detail-panel .close-btn{position:absolute;top:15px;right:15px;font-size:24px;cursor:pointer;color:#6B7280;background:none;border:none}
                    .detail-panel h3{margin-top:0;padding-right:40px;color:#361A54;border-bottom:2px solid #993AFF;padding-bottom:10px;font-weight:700}
                    .update-plan-btn{display:inline-block;background:#993AFF;color:#fff;text-decoration:none;padding:10px 20px;border-radius:6px;font-weight:600;font-size:1rem;margin-bottom:18px}
                    .update-plan-btn:hover{background:#7d1fe0;color:#fff}
                    .plan-btns{display:flex;flex-wrap:wrap;gap:10px;margin-bottom:18px}
                    .plan-btns .update-plan-btn{margin-bottom:0}
                    .update-plan-btn.summary-btn{background:#F5F0FF;color:#7d1fe0;border:1px solid #DDBDFF}
                    .update-plan-btn.summary-btn:hover{background:#EDE4FF;color:#361A54}
                    .detail-section{margin-bottom:20px}
                    .detail-section h4{color:#361A54;margin-bottom:8px;font-size:14px;font-weight:700}
                    .detail-meta{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-bottom:15px}
                    .detail-meta .meta-item{background:#F5F0FF;padding:8px 12px;border-radius:6px}
                    .detail-meta .meta-label{font-size:11px;color:#7d1fe0;text-transform:uppercase;font-weight:700}
                    .detail-meta .meta-value{font-size:14px;font-weight:600;color:#361A54}
                    .pm-cat{border:1px solid #DDBDFF;border-radius:8px;margin-bottom:8px;overflow:hidden}
                    .pm-cat-head{display:flex;align-items:center;gap:8px;padding:10px 12px;cursor:pointer;background:#F5F0FF;font-weight:700;color:#361A54;user-select:none}
                    .pm-cat-head:hover{background:#EDE4FF}
                    .pm-caret{font-size:12px;transition:transform 0.2s;flex-shrink:0}
                    .pm-cat-head.open .pm-caret{transform:rotate(90deg)}
                    .pm-cat-name{flex:1}
                    .pm-cat-count{font-size:12px;font-weight:500;color:#6B7280}
                    .pm-cat-sum{background:#993AFF;color:#fff;border-radius:12px;padding:2px 10px;font-size:12px;font-weight:700;white-space:nowrap}
                    .pm-cat-body{display:none;padding:0}
                    .pm-cat-body.open{display:block}
                    .perf-table{width:100%;border-collapse:collapse;font-size:13px}
                    .perf-table th{background:#361A54;color:#fff;padding:8px;text-align:left;border-bottom:1px solid #ddd}
                    .perf-table td{padding:8px;border-bottom:1px solid #EDE4FF}
                    .dep-list{list-style:none;padding:0}
                    .dep-list li{padding:6px 10px;margin-bottom:4px;background:#F5F0FF;border-left:3px solid #993AFF;border-radius:3px;font-size:13px}
                    .legend{display:flex;gap:15px;margin-bottom:15px;flex-wrap:wrap}
                    .legend-item{display:flex;align-items:center;gap:5px;font-size:14px;color:#374151}
                    .legend-swatch{width:18px;height:18px;border-radius:3px}
                    .summary-cards{display:flex;gap:15px;margin-bottom:20px;flex-wrap:wrap}
                    .summary-card{background:#fff;border:1px solid #DDBDFF;border-radius:10px;padding:16px 22px;min-width:150px;text-align:center}
                    .summary-card .count{font-size:32px;font-weight:800;color:#361A54}
                    .summary-card .label{font-size:14px;color:#6B7280;margin-top:4px}
                    .overlay{position:fixed;top:0;left:0;width:100vw;height:100vh;background:rgba(54,26,84,0.35);z-index:999;display:none}
                    .overlay.open{display:block}
                    .no-data{text-align:center;padding:40px;color:#6B7280;font-size:18px}
                </style>
                <script type="text/javascript">
                    <xsl:call-template name="RenderViewerAPIJSFunction"/>
                    var planDataAPI, ImpTechCapApi;
                    var allPlans = [];
                    var allRoadmaps = [];
                    var allProjects = [];
                    var techCapabilities = [];
                    var planPerfMeasures = [<xsl:for-each select="$allStrategicPlans"><xsl:variable name="thisPlanPerfMeasures" select="$planPerfMeasureInstances[name=current()/own_slot_value[slot_reference='performance_measures']/value]"/><xsl:if test="$thisPlanPerfMeasures">{"id":"<xsl:value-of select="eas:getSafeJSString(current()/name)"/>","measures":[<xsl:for-each select="$thisPlanPerfMeasures"><xsl:variable name="thisCat" select="$planPerfCategories[name=current()/own_slot_value[slot_reference='pm_category']/value]"/><xsl:variable name="thisSQV" select="$planSQValues[name=current()/own_slot_value[slot_reference='pm_performance_value']/value][1]"/>{"category":"<xsl:value-of select="eas:jsonText(string($thisCat[1]/own_slot_value[slot_reference='name']/value))"/>","value":"<xsl:value-of select="eas:jsonText(string($thisSQV/own_slot_value[slot_reference='name']/value))"/>","score":"<xsl:value-of select="$thisSQV/own_slot_value[slot_reference='service_quality_value_score']/value"/>","label":"<xsl:value-of select="eas:jsonText(string($thisSQV/own_slot_value[slot_reference='service_quality_value_value']/value))"/>","quality":"<xsl:value-of select="eas:jsonText(string($planQualities[name=$thisSQV/own_slot_value[slot_reference='usage_of_service_quality']/value][1]/own_slot_value[slot_reference='name']/value))"/>"}<xsl:if test="not(position()=last())">,</xsl:if></xsl:for-each>]}<xsl:if test="not(position()=last())">,</xsl:if></xsl:if></xsl:for-each>];
                    // Short names and references straight from the model, keyed by plan id
                    var planNames = {<xsl:for-each select="$allStrategicPlans">"<xsl:value-of select="eas:getSafeJSString(current()/name)"/>":{"short":"<xsl:value-of select="eas:jsonText(string(current()/own_slot_value[slot_reference='short_name']/value[1]))"/>","ref":"<xsl:value-of select="eas:jsonText(string(current()/own_slot_value[slot_reference='ea_reference']/value[1]))"/>"}<xsl:if test="not(position()=last())">,</xsl:if></xsl:for-each>};
                    var selectedRoadmapFilter = 'all';
                    // Multi-select set of chosen priorities. Empty set = show all priorities.
                    var selectedPriorities = {};

                    // ---- Status handling: built from whatever statuses are in the data, so renamed statuses still colour correctly ----
                    var STATUS_PALETTE = ['#0EA5E9','#E11D48','#CA8A04','#0D9488','#7C3AED','#DB2777'];
                    function normStatus(s){ return String(s || '').replace(/^\s*\d+\.\s*/, '').trim().toLowerCase(); }
                    // Returns [rank, colour] for the well-known stages, or null for anything else
                    function knownStatus(s){
                        var n = normStatus(s);
                        if (n.indexOf('backlog') !== -1) return [0, '#8E9BAE'];
                        if (n.indexOf('idea') !== -1) return [1, '#993AFF'];
                        if (n.indexOf('discover') !== -1) return [2, '#ed7d31'];
                        if (n.indexOf('governance') !== -1) return [3, '#5B2A87'];
                        if (n.indexOf('in progress') !== -1 || n.indexOf('deliver') !== -1) return [4, '#12B76A'];
                        if (n.indexOf('done') !== -1 || n.indexOf('complete') !== -1) return [5, '#2E7D32'];
                        return null;
                    }
                    var STATUS_LIST = [];      // [{name, colour}] in display order
                    var STATUS_COLOUR = {};    // status name -> colour
                    function buildStatuses(plans){
                        var names = [];
                        plans.forEach(function(p){ var s = (p.planStatus || '').trim(); if (s &amp;&amp; names.indexOf(s) === -1) names.push(s); });
                        names.sort(function(a, b){
                            var ka = knownStatus(a), kb = knownStatus(b);
                            var ra = ka ? ka[0] : 50, rb = kb ? kb[0] : 50;
                            return ra - rb || a.localeCompare(b);
                        });
                        var extra = 0;
                        STATUS_LIST = names.map(function(n){
                            var k = knownStatus(n);
                            var colour = k ? k[1] : STATUS_PALETTE[extra++ % STATUS_PALETTE.length];
                            STATUS_COLOUR[n] = colour;
                            return {name: n, colour: colour};
                        });
                    }
                    function statusColour(s){ return STATUS_COLOUR[(s || '').trim()] || '#bdc3c7'; }
                    function renderLegend(){
                        var html = STATUS_LIST.map(function(s){
                            return '&lt;div class="legend-item"&gt;&lt;div class="legend-swatch" style="background:' + s.colour + ';"&gt;&lt;/div&gt; ' + esc(s.name) + '&lt;/div&gt;';
                        }).join('');
                        document.getElementById('statusLegend').innerHTML = html;
                    }

                    // Short name if the plan has one, otherwise its full name
                    function planLabel(plan){
                        var n = planNames[plan.id];
                        return (n &amp;&amp; n.short) ? n.short : plan.name;
                    }
                    function planRef(plan){
                        var n = planNames[plan.id];
                        return plan.ea_reference || (n ? n.ref : '') || '';
                    }

                    $(document).ready(function() {
                        var apiList = ['planDataAPI', 'ImpTechCapApi'];
                        async function executeFetchAndRender() {
                            try {
                                var responses = await fetchAndRenderData(apiList);
                                planDataAPI = responses.planDataAPI;
                                ImpTechCapApi = responses.ImpTechCapApi;
                                console.log('planDataAPI:', planDataAPI);
                                console.log('ImpTechCapApi:', ImpTechCapApi);
                                console.log('Embedded planPerfMeasures:', planPerfMeasures);
                                // Exclude plans with no status set, and any left over in the old "Outside DSP" status
                                allPlans = (planDataAPI.allPlans || []).filter(function(p) {
                                    var st = (p.planStatus || '').trim();
                                    if (st === '' || st.toLowerCase() === 'not set') return false;
                                    if (st === '0. Roadmap Idea (Outside DSP 25-32)') return false;
                                    return true;
                                });
                                buildStatuses(allPlans);
                                renderLegend();
                                allRoadmaps = planDataAPI.roadmaps || [];
                                allProjects = planDataAPI.allProject || [];
                                techCapabilities = ImpTechCapApi.technology_capabilities || [];
                                buildFilters();
                                renderView();
                            } catch (error) {
                                console.error('Error loading view data:', error);
                            }
                        }
                        executeFetchAndRender();
                    });

                    function buildFilters() {
                        var roadmapSelect = document.getElementById('filterRoadmap');
                        roadmapSelect.innerHTML = '&lt;option value="all"&gt;All Roadmaps&lt;/option&gt;';
                        allRoadmaps.forEach(function(rm) {
                            var opt = document.createElement('option');
                            opt.value = rm.id;
                            opt.textContent = rm.name;
                            roadmapSelect.appendChild(opt);
                        });
                        // Build priority options from planPerfMeasures - unique values where category = Priority
                        var priorities = new Map();
                        planPerfMeasures.forEach(function(planPerf) {
                            if (planPerf.measures) {
                                planPerf.measures.forEach(function(m) {
                                    var pv = m.label || m.value;
                                    if (m.category &amp;&amp; m.category.toLowerCase().indexOf('priority') !== -1 &amp;&amp; pv) {
                                        // Determine sort order from the priority label
                                        var order = 99;
                                        if (pv.indexOf('Non-Negotiable') !== -1) order = 0;
                                        else if (pv.indexOf('P1') !== -1) order = 1;
                                        else if (pv.indexOf('P2') !== -1) order = 2;
                                        else if (pv.indexOf('P3') !== -1) order = 3;
                                        else if (pv.indexOf('P4') !== -1) order = 4;
                                        else if (pv.indexOf('P5') !== -1) order = 5;
                                        else if (pv.indexOf('P6') !== -1) order = 6;
                                        else if (pv.indexOf('P7') !== -1) order = 7;
                                        else if (pv.indexOf('P8') !== -1) order = 8;
                                        if (!priorities.has(pv)) {
                                            priorities.set(pv, order);
                                        }
                                    }
                                });
                            }
                        });
                        // Sort by order (Non-Negotiable=0, P1=1, P2=2... P8=8)
                        var sortedPriorities = Array.from(priorities.entries()).sort(function(a, b) { return a[1] - b[1]; });
                        // Render multi-select priority checkboxes
                        var prWrap = document.getElementById('priorityChecks');
                        var prHtml = '';
                        sortedPriorities.forEach(function(entry) {
                            var val = entry[0];
                            prHtml += '&lt;label class="pr-chk" data-priority="' + esc(val) + '"&gt;'
                                + '&lt;input type="checkbox" value="' + esc(val) + '" onchange="onPriorityToggle(this)"/&gt;'
                                + esc(val) + '&lt;/label&gt;';
                        });
                        prWrap.innerHTML = prHtml || '&lt;span style="color:#9CA3AF;font-size:0.85rem;"&gt;No priorities found&lt;/span&gt;';

                        roadmapSelect.addEventListener('change', function() {
                            selectedRoadmapFilter = this.value;
                            renderView();
                        });
                        document.getElementById('sortBy').addEventListener('change', function() {
                            sortMode = this.value;
                            renderView();
                        });
                    }

                    function esc(s){ if(s===null||s===undefined) return ''; return String(s).replace(/&amp;/g,'&amp;amp;').replace(/&lt;/g,'&amp;lt;').replace(/&gt;/g,'&amp;gt;').replace(/"/g,'&amp;quot;'); }

                    function onPriorityToggle(cb) {
                        if (cb.checked) { selectedPriorities[cb.value] = true; }
                        else { delete selectedPriorities[cb.value]; }
                        if (cb.parentNode) cb.parentNode.classList.toggle('checked', cb.checked);
                        renderView();
                    }

                    function priorityAll() {
                        selectedPriorities = {};
                        var boxes = document.querySelectorAll('#priorityChecks input[type=checkbox]');
                        boxes.forEach(function(b){ b.checked = false; b.parentNode.classList.remove('checked'); });
                        renderView();
                    }

                    function getPlansForRoadmap(roadmapId) {
                        var rm = allRoadmaps.find(function(r) { return r.id === roadmapId; });
                        if (!rm) return [];
                        return rm.strategicPlans || [];
                    }

                    function filterPlans() {
                        var filtered = allPlans.slice();
                        if (selectedRoadmapFilter !== 'all') {
                            var planIdsInRoadmap = getPlansForRoadmap(selectedRoadmapFilter);
                            filtered = filtered.filter(function(plan) {
                                return planIdsInRoadmap.indexOf(plan.id) !== -1;
                            });
                        }
                        var chosen = Object.keys(selectedPriorities);
                        if (chosen.length &gt; 0) {
                            filtered = filtered.filter(function(plan) {
                                return selectedPriorities[getPlanPriority(plan.id)] === true;
                            });
                        }
                        return filtered;
                    }

                    function getPlanPriority(planId) {
                        var planPerf = planPerfMeasures.find(function(pp) { return pp.id === planId; });
                        if (!planPerf || !planPerf.measures) return '';
                        for (var i = 0; i &lt; planPerf.measures.length; i++) {
                            var m = planPerf.measures[i];
                            if (m.category &amp;&amp; m.category.toLowerCase().indexOf('priority') !== -1) {
                                return m.label || m.value || '';
                            }
                        }
                        return '';
                    }

                    // ---- Performance measures grouped by category, with a calculated summary per category ----
                    var PM_CAT_ORDER = ['Priority', 'DSP - Benefit', 'DSP - Sizing', 'Risk Score'];
                    function pmEsc(s){ return String(s === null || s === undefined ? '' : s).replace(/&amp;/g,'&amp;amp;').replace(/&lt;/g,'&amp;lt;').replace(/&gt;/g,'&amp;gt;'); }

                    // Red-dot rules for high scores, by category:
                    //   Priority: score 0 or 1   DSP - Benefit: over 2   DSP - Sizing: over 3
                    var PM_RED = {
                        'Priority': function(s){ return s &lt;= 1; },
                        'DSP - Benefit': function(s){ return s &gt; 2; },
                        'DSP - Sizing': function(s){ return s &gt; 3; }
                    };
                    function pmIsRed(cat, score){
                        var rule = PM_RED[cat];
                        var n = parseFloat(score);
                        return !!rule &amp;&amp; !isNaN(n) &amp;&amp; rule(n);
                    }
                    function redDot(){ return '&lt;span class="pm-red" title="High score"&gt;&lt;/span&gt;'; }
                    // The score a category is judged on: the single measure's score, or the average of several
                    function pmCategoryScore(ms){
                        var scores = ms.map(function(m){ return parseFloat(m.score); }).filter(function(n){ return !isNaN(n); });
                        if (!scores.length) return NaN;
                        return scores.reduce(function(a, b){ return a + b; }, 0) / scores.length;
                    }

                    // Summary for one category: a single measure shows its value label; several show the average score
                    function pmCategorySummary(ms){
                        var scores = ms.map(function(m){ return parseFloat(m.score); }).filter(function(n){ return !isNaN(n); });
                        if (ms.length === 1) return ms[0].label || ms[0].value || '-';
                        if (!scores.length) return ms.length + ' measures';
                        var sum = scores.reduce(function(a, b){ return a + b; }, 0);
                        return 'Avg ' + (sum / scores.length).toFixed(1);
                    }

                    function perfCategoriesHtml(measures){
                        var groups = {};
                        measures.forEach(function(m){
                            var key = m.category || 'Uncategorised';
                            (groups[key] = groups[key] || []).push(m);
                        });
                        var keys = Object.keys(groups).sort(function(a, b){
                            var ia = PM_CAT_ORDER.indexOf(a), ib = PM_CAT_ORDER.indexOf(b);
                            if (ia === -1) ia = 98; if (ib === -1) ib = 98;
                            if (a === 'Uncategorised') ia = 99; if (b === 'Uncategorised') ib = 99;
                            return ia - ib || a.localeCompare(b);
                        });
                        var html = '';
                        keys.forEach(function(k){
                            var ms = groups[k].slice().sort(function(a, b){ return (a.quality || '').localeCompare(b.quality || ''); });
                            html += '&lt;div class="pm-cat"&gt;';
                            html += '&lt;div class="pm-cat-head" onclick="togglePmCat(this)"&gt;&lt;span class="pm-caret"&gt;&#9656;&lt;/span&gt;&lt;span class="pm-cat-name"&gt;' + pmEsc(k) + '&lt;/span&gt;'
                                + '&lt;span class="pm-cat-count"&gt;' + ms.length + (ms.length === 1 ? ' measure' : ' measures') + '&lt;/span&gt;'
                                + (pmIsRed(k, pmCategoryScore(ms)) ? redDot() : '')
                                + '&lt;span class="pm-cat-sum"&gt;' + pmEsc(pmCategorySummary(ms)) + '&lt;/span&gt;&lt;/div&gt;';
                            html += '&lt;div class="pm-cat-body"&gt;&lt;table class="perf-table"&gt;&lt;thead&gt;&lt;tr&gt;&lt;th&gt;Measure&lt;/th&gt;&lt;th&gt;Value&lt;/th&gt;&lt;th&gt;Score&lt;/th&gt;&lt;/tr&gt;&lt;/thead&gt;&lt;tbody&gt;';
                            ms.forEach(function(m){
                                html += '&lt;tr&gt;&lt;td&gt;' + pmEsc(m.quality || '-') + '&lt;/td&gt;&lt;td&gt;' + pmEsc(m.label || m.value || '-') + '&lt;/td&gt;&lt;td&gt;' + pmEsc(m.score === '' || m.score === undefined ? '-' : m.score) + (pmIsRed(k, m.score) ? ' ' + redDot() : '') + '&lt;/td&gt;&lt;/tr&gt;';
                            });
                            html += '&lt;/tbody&gt;&lt;/table&gt;&lt;/div&gt;&lt;/div&gt;';
                        });
                        return html;
                    }
                    function togglePmCat(head){
                        head.classList.toggle('open');
                        var body = head.nextElementSibling;
                        if (body) body.classList.toggle('open');
                    }

                    // ---- Sorting (applies within each roadmap group) ----
                    var sortMode = 'ref';
                    function priorityRank(label){
                        var s = String(label || '');
                        if (!s) return 999;                       // no priority sorts last
                        if (s.indexOf('Non-Negotiable') !== -1) return 0;
                        var m = /P(\d+)/.exec(s);
                        return m ? parseInt(m[1], 10) : 99;
                    }
                    // Benefit score = score of the plan's "DSP - Benefit" category (average if several measures)
                    function benefitScore(plan){
                        var ms = getPlanMeasures(plan.id).filter(function(m){ return m.category === 'DSP - Benefit'; });
                        var s = pmCategoryScore(ms);
                        return isNaN(s) ? null : s;
                    }
                    function refCompare(a, b){
                        return String(planRef(a)).localeCompare(String(planRef(b)), undefined, {numeric: true, sensitivity: 'base'})
                            || String(planLabel(a)).localeCompare(String(planLabel(b)));
                    }
                    function planComparator(a, b){
                        if (sortMode === 'priority') {
                            var d = priorityRank(getPlanPriority(a.id)) - priorityRank(getPlanPriority(b.id));
                            return d || refCompare(a, b);
                        }
                        if (sortMode === 'benefit') {
                            var sa = benefitScore(a), sb = benefitScore(b);
                            if (sa === null &amp;&amp; sb === null) return refCompare(a, b);
                            if (sa === null) return 1;            // plans with no benefit score sort last
                            if (sb === null) return -1;
                            return (sb - sa) || refCompare(a, b);  // highest benefit first
                        }
                        return refCompare(a, b);
                    }

                    function getPlanMeasures(planId) {
                        var planPerf = planPerfMeasures.find(function(pp) { return pp.id === planId; });
                        if (!planPerf || !planPerf.measures) return [];
                        return planPerf.measures;
                    }

                    function getRoadmapForPlan(planId) {
                        for (var i = 0; i &lt; allRoadmaps.length; i++) {
                            var rm = allRoadmaps[i];
                            if (rm.strategicPlans &amp;&amp; rm.strategicPlans.indexOf(planId) !== -1) {
                                return rm.name;
                            }
                        }
                        return 'Unassigned';
                    }

                    function getTechCapDependencies(plan) {
                        var deps = [];
                        if (plan.dependsOn &amp;&amp; plan.dependsOn.length &gt; 0) {
                            plan.dependsOn.forEach(function(depId) {
                                var techCap = techCapabilities.find(function(tc) { return tc.id === depId; });
                                if (techCap) {
                                    deps.push(techCap);
                                } else {
                                    var depPlan = allPlans.find(function(p) { return p.id === depId; });
                                    if (depPlan) {
                                        deps.push({ id: depId, name: depPlan.name, type: 'plan' });
                                    }
                                }
                            });
                        }
                        if (plan.planP2E &amp;&amp; plan.planP2E.length &gt; 0) {
                            plan.planP2E.forEach(function(p2e) {
                                var techCap = techCapabilities.find(function(tc) { return tc.id === p2e; });
                                if (techCap) {
                                    deps.push(techCap);
                                }
                            });
                        }
                        return deps;
                    }

                    function getProjectsForPlan(planId) {
                        return allProjects.filter(function(proj) {
                            return proj.strategicPlans &amp;&amp; proj.strategicPlans.some(function(sp) {
                                return sp.id === planId;
                            });
                        });
                    }

                    function renderView() {
                        var plans = filterPlans();
                        if (plans.length === 0) {
                            document.getElementById('roadmapArea').innerHTML = '&lt;div class="no-data"&gt;No strategic plans match the current filters.&lt;/div&gt;';
                            updateSummary(plans);
                            return;
                        }
                        var minDate = new Date(2025, 0, 1);
                        var maxDate = new Date(2032, 11, 31);
                        var totalMs = maxDate.getTime() - minDate.getTime();
                        var years = [];
                        for (var y = 2025; y &lt;= 2032; y++) {
                            years.push(y);
                        }
                        var html = '&lt;div class="timeline-header"&gt;';
                        html += '&lt;div class="timeline-label"&gt;&lt;span class="col-ref"&gt;Ref&lt;/span&gt;&lt;span class="col-name"&gt;Strategic Plan&lt;/span&gt;&lt;/div&gt;';
                        html += '&lt;div class="timeline-scale"&gt;';
                        years.forEach(function(yr) {
                            html += '&lt;span&gt;' + yr + '&lt;/span&gt;';
                        });
                        html += '&lt;/div&gt;&lt;/div&gt;';
                        var groupedByRoadmap = {};
                        plans.forEach(function(plan) {
                            var rmName = getRoadmapForPlan(plan.id);
                            if (!groupedByRoadmap[rmName]) groupedByRoadmap[rmName] = [];
                            groupedByRoadmap[rmName].push(plan);
                        });
                        Object.keys(groupedByRoadmap).sort().forEach(function(rmName) {
                            groupedByRoadmap[rmName].sort(planComparator);
                            html += '&lt;div style="margin-top:12px;margin-bottom:6px;font-weight:700;font-size:15px;color:#361A54;border-bottom:1px solid #DDBDFF;padding-bottom:4px;"&gt;' + rmName + '&lt;/div&gt;';
                            groupedByRoadmap[rmName].forEach(function(plan) {
                                var startDate = plan.validStartDate ? new Date(plan.validStartDate) : minDate;
                                var endDate = plan.validEndDate ? new Date(plan.validEndDate) : new Date(2028, 11, 31);
                                var leftPct = ((startDate.getTime() - minDate.getTime()) / totalMs) * 100;
                                var widthPct = ((endDate.getTime() - startDate.getTime()) / totalMs) * 100;
                                if (leftPct &lt; 0) leftPct = 0;
                                if (widthPct &lt; 2) widthPct = 2;
                                if (leftPct + widthPct &gt; 100) widthPct = 100 - leftPct;
                                var noStart = !plan.validStartDate;
                                var shownName = planLabel(plan);
                                var tip = esc(plan.name) + (plan.planStatus ? ' (' + esc(plan.planStatus) + ')' : '');
                                html += '&lt;div class="plan-row' + (noStart ? ' unplanned' : '') + '"&gt;';
                                html += '&lt;div class="plan-ref"&gt;' + esc(planRef(plan)) + '&lt;/div&gt;';
                                html += '&lt;div class="plan-name" title="' + tip + '" onclick="showPlanDetail(\'' + plan.id + '\')" style="cursor:pointer;color:#361A54;"&gt;' + esc(shownName) + '&lt;/div&gt;';
                                html += '&lt;div class="plan-bar-container"&gt;';
                                if (noStart) {
                                    html += '&lt;span style="font-size:13px;color:#9CA3AF;font-style:italic;line-height:28px;"&gt;No current start date&lt;/span&gt;';
                                } else {
                                    html += '&lt;div class="plan-bar" style="background:' + statusColour(plan.planStatus) + ';left:' + leftPct + '%;width:' + widthPct + '%;" onclick="showPlanDetail(\'' + plan.id + '\')" title="' + tip + '"&gt;';
                                    html += '&lt;/div&gt;';
                                }
                                html += '&lt;/div&gt;&lt;/div&gt;';
                            });
                        });
                        document.getElementById('roadmapArea').innerHTML = html;
                        updateSummary(plans);
                    }

                    function updateSummary(plans) {
                        // One card per status found in the data, plus the total
                        var html = '&lt;div class="summary-card"&gt;&lt;div class="count"&gt;' + plans.length + '&lt;/div&gt;&lt;div class="label"&gt;Total Plans&lt;/div&gt;&lt;/div&gt;';
                        STATUS_LIST.forEach(function(s) {
                            var n = plans.filter(function(p) { return (p.planStatus || '').trim() === s.name; }).length;
                            html += '&lt;div class="summary-card"&gt;&lt;div class="count" style="color:' + s.colour + ';"&gt;' + n + '&lt;/div&gt;&lt;div class="label"&gt;' + esc(s.name) + '&lt;/div&gt;&lt;/div&gt;';
                        });
                        document.getElementById('summaryCards').innerHTML = html;
                    }

                    function showPlanDetail(planId) {
                        var plan = allPlans.find(function(p) { return p.id === planId; });
                        if (!plan) return;
                        var html = '';
                        html += '&lt;h3&gt;' + plan.name + '&lt;/h3&gt;';
                        // Update Plan button -&gt; Strategic Plan Editor for this plan
                        var editUrl = 'report?XML=reportXML.xml&amp;PMA=' + encodeURIComponent(plan.id)
                            + '&amp;cl=en-gb&amp;XSL=ess_editor.xsl&amp;LABEL=' + encodeURIComponent('Strategic Plan Editor')
                            + '&amp;EDITOR=store_110_Class30000';
                        // View Plan Summary button -&gt; the UCL strategic plan summary view for this plan
                        var summaryUrl = 'report?XML=reportXML.xml&amp;PMA=' + encodeURIComponent(plan.id)
                            + '&amp;cl=en-gb&amp;XSL=' + encodeURIComponent('user/ucl_strategic_plan_summary.xsl')
                            + '&amp;PAGEXSL=&amp;LABEL=' + encodeURIComponent('Strategic Plan Summary -' + plan.id + 'Link')
                            + '&amp;essscope=' + encodeURIComponent('W10%3D');
                        html += '&lt;div class="plan-btns"&gt;&lt;a class="update-plan-btn" href="' + editUrl + '" target="_blank" rel="noopener"&gt;&#9998; Update Plan&lt;/a&gt;'
                            + '&lt;a class="update-plan-btn summary-btn" href="' + summaryUrl + '" target="_blank" rel="noopener"&gt;&#128202; View Plan Summary&lt;/a&gt;&lt;/div&gt;';
                        html += '&lt;div class="detail-meta"&gt;';
                        html += '&lt;div class="meta-item"&gt;&lt;div class="meta-label"&gt;Status&lt;/div&gt;&lt;div class="meta-value"&gt;' + (plan.planStatus || 'Not Set') + '&lt;/div&gt;&lt;/div&gt;';
                        html += '&lt;div class="meta-item"&gt;&lt;div class="meta-label"&gt;Roadmap&lt;/div&gt;&lt;div class="meta-value"&gt;' + getRoadmapForPlan(plan.id) + '&lt;/div&gt;&lt;/div&gt;';
                        html += '&lt;div class="meta-item"&gt;&lt;div class="meta-label"&gt;Start Date&lt;/div&gt;&lt;div class="meta-value"&gt;' + (plan.validStartDate || 'Not Set') + '&lt;/div&gt;&lt;/div&gt;';
                        html += '&lt;div class="meta-item"&gt;&lt;div class="meta-label"&gt;End Date&lt;/div&gt;&lt;div class="meta-value"&gt;' + (plan.validEndDate || 'Not Set') + '&lt;/div&gt;&lt;/div&gt;';
                        html += '&lt;/div&gt;';
                        // Performance Measures / Priority (shown above the description)
                        var planPriority = getPlanPriority(planId);
                        var measures = getPlanMeasures(planId);
                        html += '&lt;div class="detail-section"&gt;&lt;h4&gt;Performance Measures&lt;/h4&gt;';
                        if (planPriority) {
                            html += '&lt;p&gt;&lt;strong&gt;Priority:&lt;/strong&gt; ' + planPriority + '&lt;/p&gt;';
                        }
                        if (measures.length &gt; 0) {
                            html += perfCategoriesHtml(measures);
                        } else {
                            html += '&lt;p style="color:#999;"&gt;No performance measures found for this plan.&lt;/p&gt;';
                        }
                        html += '&lt;/div&gt;';
                        if (plan.description) {
                            html += '&lt;div class="detail-section"&gt;&lt;h4&gt;Description&lt;/h4&gt;&lt;p&gt;' + plan.description + '&lt;/p&gt;&lt;/div&gt;';
                        }
                        var planProjects = getProjectsForPlan(planId);
                        html += '&lt;div class="detail-section"&gt;&lt;h4&gt;Associated Projects (' + planProjects.length + ')&lt;/h4&gt;';
                        if (planProjects.length &gt; 0) {
                            html += '&lt;table class="perf-table"&gt;&lt;thead&gt;&lt;tr&gt;&lt;th&gt;Project&lt;/th&gt;&lt;th&gt;Priority&lt;/th&gt;&lt;th&gt;Status&lt;/th&gt;&lt;th&gt;Start&lt;/th&gt;&lt;th&gt;End&lt;/th&gt;&lt;/tr&gt;&lt;/thead&gt;&lt;tbody&gt;';
                            planProjects.forEach(function(proj) {
                                html += '&lt;tr&gt;';
                                html += '&lt;td&gt;' + proj.name + '&lt;/td&gt;';
                                html += '&lt;td&gt;' + (proj.priority || '-') + '&lt;/td&gt;';
                                html += '&lt;td&gt;' + (proj.lifecycleStatus || '-') + '&lt;/td&gt;';
                                html += '&lt;td&gt;' + (proj.proposedStartDate || proj.actualStartDate || '-') + '&lt;/td&gt;';
                                html += '&lt;td&gt;' + (proj.targetEndDate || proj.forecastEndDate || '-') + '&lt;/td&gt;';
                                html += '&lt;/tr&gt;';
                            });
                            html += '&lt;/tbody&gt;&lt;/table&gt;';
                        } else {
                            html += '&lt;p style="color:#999;"&gt;No projects linked to this plan.&lt;/p&gt;';
                        }
                        html += '&lt;/div&gt;';
                        if (plan.objectives &amp;&amp; plan.objectives.length &gt; 0) {
                            html += '&lt;div class="detail-section"&gt;&lt;h4&gt;Objectives&lt;/h4&gt;&lt;ul&gt;';
                            plan.objectives.forEach(function(obj) {
                                html += '&lt;li&gt;' + (obj.name || obj) + '&lt;/li&gt;';
                            });
                            html += '&lt;/ul&gt;&lt;/div&gt;';
                        }
                        if (plan.drivers &amp;&amp; plan.drivers.length &gt; 0) {
                            html += '&lt;div class="detail-section"&gt;&lt;h4&gt;Drivers&lt;/h4&gt;&lt;ul&gt;';
                            plan.drivers.forEach(function(d) {
                                html += '&lt;li&gt;' + (d.name || d) + '&lt;/li&gt;';
                            });
                            html += '&lt;/ul&gt;&lt;/div&gt;';
                        }
                        var techDeps = getTechCapDependencies(plan);
                        html += '&lt;div class="detail-section"&gt;&lt;h4&gt;Technology Capability Dependencies (' + techDeps.length + ')&lt;/h4&gt;';
                        if (techDeps.length &gt; 0) {
                            html += '&lt;ul class="dep-list"&gt;';
                            techDeps.forEach(function(dep) {
                                var icon = dep.type === 'plan' ? '[Plan]' : '&#x2699;';
                                html += '&lt;li&gt;' + icon + ' ' + dep.name;
                                if (dep.domain) html += ' &lt;span style="color:#888;font-size:11px;"&gt;(' + dep.domain + ')&lt;/span&gt;';
                                html += '&lt;/li&gt;';
                            });
                            html += '&lt;/ul&gt;';
                        } else {
                            html += '&lt;p style="color:#999;"&gt;No technology capability dependencies recorded.&lt;/p&gt;';
                        }
                        html += '&lt;/div&gt;';
                        document.getElementById('detailContent').innerHTML = html;
                        document.getElementById('detailPanel').classList.add('open');
                        document.getElementById('overlay').classList.add('open');
                    }

                    function closePlanDetail() {
                        document.getElementById('detailPanel').classList.remove('open');
                        document.getElementById('overlay').classList.remove('open');
                    }
                </script>
            </head>
            <body>
                <xsl:call-template name="Heading"/>
                <xsl:call-template name="ViewUserScopingUI"/>
                <div class="view-wrapper">
                    <h1>Explore UCL's Digital Strategic Plan</h1>
                    <p class="subtitle">Explore strategic plans on a timeline, filter by roadmap and priority, and drill into plan details including technology capability dependencies.</p>
                    <div class="summary-cards" id="summaryCards"></div>
                    <div class="filters-bar">
                        <div class="filter-group"><label for="filterRoadmap">Roadmap:</label><select id="filterRoadmap"><option value="all">All Roadmaps</option></select></div>
                        <div class="filter-group"><label for="sortBy">Sort by:</label>
                            <select id="sortBy">
                                <option value="ref">Reference</option>
                                <option value="priority">Priority</option>
                                <option value="benefit">Benefits (highest first)</option>
                            </select>
                        </div>
                        <div class="filter-group">
                            <label>Priority <span style="font-weight:400;color:#9CA3AF;font-size:0.82rem;">(select one or more; none = all)</span></label>
                            <div class="priority-checks" id="priorityChecks"></div>
                            <div class="pr-actions"><a onclick="priorityAll()">Clear / show all</a></div>
                        </div>
                    </div>
                    <div class="legend" id="statusLegend"></div>
                    <div class="roadmap-container" id="mainContent">
                        <div id="roadmapArea"><p>Loading strategic plans...</p></div>
                    </div>
                </div>
                <div class="overlay" id="overlay" onclick="closePlanDetail()"/>
                <div class="detail-panel" id="detailPanel">
                    <button class="close-btn" onclick="closePlanDetail()">x</button>
                    <div id="detailContent"/>
                </div>
                <xsl:call-template name="Footer"/>
            </body>
        </html>
    </xsl:template>
</xsl:stylesheet>
