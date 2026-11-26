<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet version="2.0" xpath-default-namespace="http://protege.stanford.edu/xml" xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:xalan="http://xml.apache.org/xslt" xmlns:pro="http://protege.stanford.edu/xml" xmlns:eas="http://www.enterprise-architecture.org/essential" xmlns:functx="http://www.functx.com" xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:ess="http://www.enterprise-architecture.org/essential/errorview">
    <xsl:import href="../common/core_js_functions.xsl"/>
    <xsl:include href="../common/core_doctype.xsl"/>
    <xsl:include href="../common/core_common_head_content.xsl"/>
    <xsl:include href="../common/core_header.xsl"/>
    <xsl:include href="../common/core_footer.xsl"/>
    <xsl:output method="html" omit-xml-declaration="yes" indent="yes"/>
    <xsl:param name="param1"/>
    <xsl:param name="viewScopeTermIds"/>

    <!-- ===== Model variables ===== -->
    <xsl:variable name="allGA" select="/node()/simple_instance[type='Group_Actor']"/>
    <xsl:variable name="allA2R" select="/node()/simple_instance[type='ACTOR_TO_ROLE_RELATION']"/>
    <xsl:variable name="allBusRoles" select="/node()/simple_instance[type=('Group_Business_Role','Individual_Business_Role')]"/>
    <!-- Group Status (maturity): performance measure -> value -> Element_Style colour -->
    <xsl:variable name="allPMs" select="/node()/simple_instance[type='Business_Performance_Measure' or supertype='Performance_Measure']"/>
    <xsl:variable name="statusCat" select="/node()/simple_instance[type='Performance_Measure_Category'][own_slot_value[slot_reference='name']/value='Group Status']"/>
    <xsl:variable name="allSQV" select="/node()/simple_instance[type='Business_Service_Quality_Value' or supertype='Service_Quality_Value']"/>
    <xsl:variable name="allStyles" select="/node()/simple_instance[type='Element_Style']"/>
    <xsl:variable name="allExtLinks" select="/node()/simple_instance[type='External_Reference_Link']"/>

    <!-- Top of the tree: the Architecture Steering Committee, then up to five levels of contained_sub_actors -->
    <xsl:variable name="steering" select="$allGA[own_slot_value[slot_reference='name']/value='Architecture Steering Committee']"/>
    <xsl:variable name="l1" select="$allGA[name = $steering/own_slot_value[slot_reference='contained_sub_actors']/value]"/>
    <xsl:variable name="l2" select="$allGA[name = $l1/own_slot_value[slot_reference='contained_sub_actors']/value]"/>
    <xsl:variable name="l3" select="$allGA[name = $l2/own_slot_value[slot_reference='contained_sub_actors']/value]"/>
    <xsl:variable name="l4" select="$allGA[name = $l3/own_slot_value[slot_reference='contained_sub_actors']/value]"/>
    <xsl:variable name="l5" select="$allGA[name = $l4/own_slot_value[slot_reference='contained_sub_actors']/value]"/>
    <xsl:variable name="govActors" select="$steering | $l1 | $l2 | $l3 | $l4 | $l5"/>

    <!-- JSON-safe text escaper -->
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
                <title>UCL Architecture Governance</title>
                <style>
                    @import url('https://fonts.googleapis.com/css2?family=DM+Sans:ital,opsz,wght@0,9..40,100..1000;1,9..40,100..1000&amp;display=swap');
                    .view-wrapper{padding:20px;max-width:1600px;margin:80px auto 0 auto;font-family:'DM Sans',sans-serif;color:#111827;font-size:1.1rem}
                    .view-wrapper h1{color:#361A54;margin-bottom:4px;font-weight:800}
                    .subtitle{color:#6B7280;margin-bottom:22px;font-size:0.9rem}

                    /* Frame: bracket line down the left from the committee to the foundations band */
                    .gov-frame{position:relative;padding-left:34px}
                    /* Spine runs from the committee down to the last row; its top/height are set in script.
                       Each box that hangs off it (committee, zones, foundations) draws a short tick back to it. */
                    .gov-spine{position:absolute;left:6px;width:0;border-left:2px solid #C9B3E6;pointer-events:none}
                    .banner::before,.zone-band::before,.foundation::before{content:'';position:absolute;right:100%;top:50%;width:28px;border-top:2px solid #C9B3E6}

                    /* Committee banner */
                    .banner{position:relative;background:#EDE4FF;border:1px solid #B79BE6;border-radius:12px;padding:18px 48px;text-align:center;cursor:pointer;margin-bottom:14px;color:#361A54;font-size:1.7rem;font-weight:700;transition:box-shadow 0.15s}
                    .banner:hover{box-shadow:0 3px 12px rgba(54,26,84,0.2)}

                    /* Three column grid: Zone | Decides | Working groups and forums */
                    .gov-grid-head{display:grid;grid-template-columns:240px 1fr 1fr;column-gap:14px;padding:0 15px}
                    /* Each zone sits in its own very light grey band, matching the green Foundations band */
                    .zone-band{position:relative;margin-top:12px;background:#F4F4F5;border:1px solid #E5E7EB;border-radius:14px;padding:14px;display:grid;grid-template-columns:240px 1fr 1fr;column-gap:14px;align-items:center}
                    .zone-band .zone-card{background:transparent;border:none;padding-left:8px}
                    .zone-band .zone-card:hover{background:rgba(0,0,0,0.04)}
                    .zone-band .grp.working{background:#fff;border-color:#E5E7EB}
                    .zone-band .grp.working:hover{background:#FAFAFA}
                    .gov-head{font-size:1.2rem;color:#6B7280;font-weight:600;padding:0 4px}
                    .cell{display:flex;flex-direction:column;gap:8px;justify-content:center}

                    .zone-card{position:relative;background:#FAFAFA;border:1px solid #E5E7EB;border-radius:10px;padding:14px 40px 14px 16px;font-weight:800;font-size:1.55rem;color:#111827;cursor:pointer;display:flex;align-items:center;line-height:1.2;transition:background 0.15s}
                    .zone-card:hover{background:#F3F4F6}
                    .zone-flag{display:block;font-size:0.95rem;font-weight:600;color:#B45309;margin-top:4px}

                    .grp{position:relative;border-radius:10px;padding:16px 44px;text-align:center;cursor:pointer;font-size:1.35rem;line-height:1.3;transition:box-shadow 0.15s,background 0.15s}
                    .grp.decides{background:#EDE4FF;border:1px solid #B79BE6;color:#361A54;font-weight:500}
                    .grp.decides:hover{background:#E1D2FB;box-shadow:0 2px 8px rgba(54,26,84,0.18)}
                    .grp.working{background:#FAFAFA;border:1px solid #E5E7EB;color:#374151}
                    .grp.working:hover{background:#F3F4F6;box-shadow:0 2px 8px rgba(0,0,0,0.1)}
                    .grp.none{background:transparent;border:1px dashed #D1D5DB;color:#9CA3AF;cursor:default;display:flex;align-items:center;justify-content:center}

                    /* Foundations band */
                    .foundation{position:relative;margin-top:14px;background:#E3F4EC;border:1px solid #9AD5B8;border-radius:14px;padding:14px;display:grid;grid-template-columns:240px 1fr 1fr;column-gap:14px;align-items:center}
                    .foundation .f-zone{cursor:pointer;padding:6px 8px}
                    .foundation .f-title{font-size:1.55rem;font-weight:800;color:#0B6B43}
                    .foundation .f-sub{font-size:1.2rem;color:#0B6B43;margin-top:2px}
                    .foundation .grp.decides{padding:28px 16px}
                    .foundation .grp.working{background:#fff;border-color:#D1E7DB}
                    .foundation .grp.working:hover{background:#F6FBF8}

                    /* Maturity (group status) dot and legend */
                    .dot{display:inline-block;width:16px;height:16px;border-radius:50%;margin-right:10px;vertical-align:middle;border:1px solid rgba(0,0,0,0.2);flex-shrink:0}
                    .gov-legend{display:flex;flex-wrap:wrap;gap:18px;align-items:center;margin-bottom:16px;font-size:1.1rem;color:#374151}
                    .gov-legend .lg-title{font-weight:700;color:#361A54}
                    .gov-legend .lg-item{display:inline-flex;align-items:center}
                    /* Dots sit at the right edge of boxes, vertically centred, so the text stays centred */
                    .grp .dot,.banner .dot,.zone-card .dot{position:absolute;right:16px;top:50%;margin:0;transform:translateY(-50%)}
                    .gov-legend .dot{margin-right:7px}
                    .sb-status{display:flex;align-items:center}
                    .sb-btns{display:flex;flex-wrap:wrap;gap:10px;margin-bottom:20px}
                    .sb-edit-btn{display:inline-block;background:#993AFF;color:#fff;text-decoration:none;padding:11px 20px;border-radius:6px;font-weight:600;font-size:1.15rem}
                    .sb-edit-btn:hover{background:#7d1fe0;color:#fff}
                    .sb-edit-btn.sb-link-btn{background:#F5F0FF;color:#7d1fe0;border:1px solid #DDBDFF}
                    .sb-edit-btn.sb-link-btn:hover{background:#EDE4FF;color:#361A54}
                    .section-note{margin:18px 0 8px 0;font-size:0.95rem;color:#6B7280}
                    .no-data{text-align:center;padding:40px;color:#6B7280}

                    /* Sidebar */
                    .sb-overlay{position:fixed;top:0;left:0;width:100vw;height:100vh;background:rgba(54,26,84,0.35);z-index:999;display:none}
                    .sb-overlay.open{display:block}
                    .sidebar{position:fixed;top:0;right:-540px;width:520px;max-width:94vw;height:100vh;background:#fff;box-shadow:-4px 0 24px rgba(0,0,0,0.18);z-index:1000;transition:right 0.3s ease;overflow-y:auto;padding:28px;font-family:'DM Sans',sans-serif}
                    .sidebar.open{right:0}
                    .sb-close{position:absolute;top:14px;right:16px;font-size:28px;cursor:pointer;color:#6B7280;background:none;border:none}
                    .sb-kicker{display:inline-block;font-size:0.92rem;text-transform:uppercase;letter-spacing:0.05em;font-weight:700;color:#fff;background:#7d1fe0;padding:5px 14px;border-radius:20px;margin-bottom:10px}
                    .sb-title{color:#361A54;margin:0 0 14px 0;padding-right:30px;font-size:1.9rem;font-weight:800}
                    .sb-row{margin-bottom:18px}
                    .sb-label{font-size:0.95rem;text-transform:uppercase;letter-spacing:0.04em;color:#7d1fe0;font-weight:700;margin-bottom:5px}
                    .sb-value{font-size:1.25rem;color:#222;line-height:1.55}
                    .sb-empty{color:#9CA3AF;font-style:italic}
                    .sb-list{list-style:none;padding:0;margin:0;display:flex;flex-direction:column;gap:6px}
                    .sb-list li{background:#F5F0FF;border:1px solid #DDBDFF;border-radius:8px;padding:9px 14px;font-size:1.15rem;color:#361A54}
                    .sb-list li.link{cursor:pointer;font-weight:600}
                    .sb-list li.link:hover{background:#EDE4FF}
                </style>
                <script type="text/javascript">
                    var ACTORS = [<xsl:for-each select="$govActors">
                        <xsl:sort select="own_slot_value[slot_reference='name']/value"/>
                        <xsl:variable name="a" select="current()"/>
                        <xsl:variable name="kids" select="$govActors[name = $a/own_slot_value[slot_reference='contained_sub_actors']/value]"/>
                        <xsl:variable name="parents" select="$govActors[name = $a/own_slot_value[slot_reference='is_member_of_actor']/value]"/>
                        <!-- Stakeholders on the actor, shown by relation_name -->
                        <xsl:variable name="shRels" select="$allA2R[name = $a/own_slot_value[slot_reference='stakeholders']/value]"/>
                        <!-- Roles this actor plays: actor_plays_role -> ACTOR_TO_ROLE_RELATION -> act_to_role_to_role -> business role -->
                        <xsl:variable name="roleRels" select="$allA2R[name = $a/own_slot_value[slot_reference='actor_plays_role']/value]"/>
                        <xsl:variable name="roles" select="$allBusRoles[name = $roleRels/own_slot_value[slot_reference='act_to_role_to_role']/value]"/>
                        <!-- Group Status measure for this actor -->
                        <xsl:variable name="statusPM" select="$allPMs[name = $a/own_slot_value[slot_reference='performance_measures']/value][own_slot_value[slot_reference='pm_category']/value = $statusCat/name][1]"/>
                        <xsl:variable name="statusVal" select="$allSQV[name = $statusPM/own_slot_value[slot_reference='pm_performance_value']/value]"/>
                        <xsl:variable name="statusStyle" select="$allStyles[name = $statusVal[1]/own_slot_value[slot_reference='element_styling_classes']/value]"/>
                        {
                        "id":"<xsl:value-of select="eas:jsonText(string($a/name))"/>",
                        "name":"<xsl:value-of select="eas:jsonText(string($a/own_slot_value[slot_reference='name']/value))"/>",
                        "description":"<xsl:value-of select="eas:jsonText(string($a/own_slot_value[slot_reference='description']/value))"/>",
                        "children":[<xsl:for-each select="$kids">"<xsl:value-of select="eas:jsonText(string(current()/name))"/>"<xsl:if test="not(position()=last())">,</xsl:if></xsl:for-each>],
                        "parents":[<xsl:for-each select="$parents">"<xsl:value-of select="eas:jsonText(string(current()/name))"/>"<xsl:if test="not(position()=last())">,</xsl:if></xsl:for-each>],
                        "roles":[<xsl:for-each select="$roles">"<xsl:value-of select="eas:jsonText(string(current()/own_slot_value[slot_reference='name']/value))"/>"<xsl:if test="not(position()=last())">,</xsl:if></xsl:for-each>],
                        "status":"<xsl:value-of select="eas:jsonText(string($statusVal[1]/own_slot_value[slot_reference='service_quality_value_value']/value))"/>",
                        "statusColour":"<xsl:value-of select="eas:jsonText(string($statusStyle[1]/own_slot_value[slot_reference='element_style_colour']/value))"/>",
                        "links":[<xsl:for-each select="$allExtLinks[name = $a/own_slot_value[slot_reference='external_reference_links']/value][normalize-space(own_slot_value[slot_reference='external_reference_url']/value[1])!='']">{"name":"<xsl:value-of select="eas:jsonText(string(current()/own_slot_value[slot_reference='name']/value))"/>","url":"<xsl:value-of select="eas:jsonText(string(current()/own_slot_value[slot_reference='external_reference_url']/value[1]))"/>"}<xsl:if test="not(position()=last())">,</xsl:if></xsl:for-each>],
                        "stakeholders":[<xsl:for-each select="$shRels">"<xsl:value-of select="eas:jsonText(string(current()/own_slot_value[slot_reference='relation_name']/value))"/>"<xsl:if test="not(position()=last())">,</xsl:if></xsl:for-each>]
                        }<xsl:if test="not(position()=last())">,</xsl:if>
                    </xsl:for-each>];
                    var ROOT_ID = "<xsl:value-of select="eas:jsonText(string($steering[1]/name))"/>";

                    function esc(s){ if(s===null||s===undefined) return ''; return String(s).replace(/&amp;/g,'&amp;amp;').replace(/&lt;/g,'&amp;lt;').replace(/&gt;/g,'&amp;gt;').replace(/"/g,'&amp;quot;'); }

                    var BY_ID = {};
                    ACTORS.forEach(function(a){ BY_ID[a.id] = a; });

                    function byName(a, b){ return a.name.localeCompare(b.name); }
                    function kidsOf(a){ return (a.children || []).map(function(id){ return BY_ID[id]; }).filter(Boolean).sort(byName); }

                    // Zones are identified by the business role they play, not by name
                    var ZONE_ROLE = 'Architecture Zone';
                    var FOUNDATION_ROLE = 'Foundation Architecture Zone';
                    function hasRole(a, role){ return (a.roles || []).indexOf(role) !== -1; }
                    function isFoundation(a){ return hasRole(a, FOUNDATION_ROLE); }
                    function isZone(a){ return hasRole(a, ZONE_ROLE) || isFoundation(a); }
                    function zoneLabel(a){ return a.name.replace(/^Architecture Governance\s*-\s*/i, ''); }
                    function zoneDesc(a){ return (a.description || '').replace(/^Governance Zone:\s*/i, ''); }

                    // The deciding group in a zone is the one playing the "Architecture Design Authority" role.
                    // Any other group in the zone is shown as a working group or forum.
                    var DECIDER_ROLE = 'architecture design authority';
                    function isDecider(a){
                        return (a.roles || []).some(function(r){ return String(r).trim().toLowerCase() === DECIDER_ROLE; });
                    }

                    var RENDERED = {};

                    // Maturity dot: colour comes from the Group Status value's style; grey if none is set
                    function dot(a){
                        if (!a.status) return '';
                        return '&lt;span class="dot" style="background:' + esc(a.statusColour || '#9CA3AF') + ';" title="' + esc(a.status) + '"&gt;&lt;/span&gt;';
                    }

                    function card(a, cls){
                        RENDERED[a.id] = true;
                        return '&lt;div class="grp ' + cls + '" onclick="openActor(\'' + a.id + '\')"&gt;' + dot(a) + esc(a.name) + '&lt;/div&gt;';
                    }

                    // Legend of the statuses that actually appear in the data
                    function legendHtml(){
                        var seen = {}, items = [];
                        ACTORS.forEach(function(a){
                            if (a.status &amp;&amp; !seen[a.status]){ seen[a.status] = true; items.push(a); }
                        });
                        if (!items.length) return '';
                        items.sort(function(x, y){ return x.status.localeCompare(y.status); });
                        return '&lt;div class="gov-legend"&gt;&lt;span class="lg-title"&gt;Group status:&lt;/span&gt;'
                            + items.map(function(a){ return '&lt;span class="lg-item"&gt;' + dot(a) + esc(a.status) + '&lt;/span&gt;'; }).join('') + '&lt;/div&gt;';
                    }
                    function noneCard(){ return '&lt;div class="grp none"&gt;None&lt;/div&gt;'; }

                    // All groups beneath a group (any depth), skipping ones already collected
                    function collectBelow(a, out, seen){
                        kidsOf(a).forEach(function(k){
                            if (seen[k.id]) return;
                            seen[k.id] = true;
                            out.push(k);
                            collectBelow(k, out, seen);
                        });
                    }

                    // Split a zone into the groups that decide and the working groups / forums
                    function splitZone(z){
                        var seen = {}; seen[z.id] = true;
                        var kids = kidsOf(z);
                        var deciders = kids.filter(isDecider);
                        var workers = kids.filter(function(k){ return !isDecider(k); });
                        deciders.forEach(function(d){ seen[d.id] = true; });
                        workers.forEach(function(w){ seen[w.id] = true; });
                        // groups nested under a deciding group are its working groups
                        deciders.forEach(function(d){ collectBelow(d, workers, seen); });
                        workers.forEach(function(w){ collectBelow(w, workers, seen); });
                        workers.sort(byName);
                        return {deciders: deciders, workers: workers};
                    }

                    function zoneRow(z, flag){
                        RENDERED[z.id] = true;
                        var s = splitZone(z);
                        var html = '&lt;div class="cell"&gt;&lt;div class="zone-card" onclick="openActor(\'' + z.id + '\')"&gt;&lt;div&gt;' + dot(z) + esc(zoneLabel(z))
                            + (flag ? '&lt;span class="zone-flag"&gt;No zone role assigned&lt;/span&gt;' : '') + '&lt;/div&gt;&lt;/div&gt;&lt;/div&gt;';
                        html += '&lt;div class="cell"&gt;' + (s.deciders.length ? s.deciders.map(function(d){ return card(d, 'decides'); }).join('') : noneCard()) + '&lt;/div&gt;';
                        html += '&lt;div class="cell"&gt;' + (s.workers.length ? s.workers.map(function(w){ return card(w, 'working'); }).join('') : noneCard()) + '&lt;/div&gt;';
                        return '&lt;div class="zone-band"&gt;' + html + '&lt;/div&gt;';
                    }

                    function foundationBand(z){
                        RENDERED[z.id] = true;
                        var s = splitZone(z);
                        var html = '&lt;div class="foundation"&gt;';
                        html += '&lt;div class="f-zone" onclick="openActor(\'' + z.id + '\')"&gt;&lt;div class="f-title"&gt;' + dot(z) + esc(zoneLabel(z)) + '&lt;/div&gt;&lt;div class="f-sub"&gt;Supports every zone&lt;/div&gt;&lt;/div&gt;';
                        html += '&lt;div class="cell"&gt;' + (s.deciders.length ? s.deciders.map(function(d){ return card(d, 'decides'); }).join('') : noneCard()) + '&lt;/div&gt;';
                        html += '&lt;div class="cell"&gt;' + (s.workers.length ? s.workers.map(function(w){ return card(w, 'working'); }).join('') : noneCard()) + '&lt;/div&gt;';
                        return html + '&lt;/div&gt;';
                    }

                    function render(){
                        var root = BY_ID[ROOT_ID];
                        var wrap = document.getElementById('govRoot');
                        if (!root){ wrap.innerHTML = '&lt;div class="no-data"&gt;Architecture Steering Committee not found.&lt;/div&gt;'; return; }
                        RENDERED[root.id] = true;
                        var top = kidsOf(root);
                        var zones = top.filter(function(a){ return isZone(a) &amp;&amp; !isFoundation(a); });
                        var foundations = top.filter(isFoundation);

                        var rows = '';
                        zones.forEach(function(z){ rows += zoneRow(z, false); });
                        var foundationHtml = '';
                        foundations.forEach(function(z){ foundationHtml += foundationBand(z); });

                        // Direct children of the committee that are neither a zone nor already shown under one
                        var orphans = top.filter(function(a){ return !isZone(a) &amp;&amp; !RENDERED[a.id]; });
                        orphans.forEach(function(a){ rows += zoneRow(a, true); });

                        var html = legendHtml() + '&lt;div class="gov-frame"&gt;&lt;div class="gov-spine" id="govSpine"&gt;&lt;/div&gt;';
                        html += '&lt;div class="banner" onclick="openActor(\'' + root.id + '\')"&gt;' + dot(root) + esc(root.name) + '&lt;/div&gt;';
                        html += '&lt;div class="gov-grid-head"&gt;&lt;div class="gov-head"&gt;Zone&lt;/div&gt;&lt;div class="gov-head"&gt;Decides&lt;/div&gt;&lt;div class="gov-head"&gt;Working groups and forums&lt;/div&gt;&lt;/div&gt;' + rows;
                        html += foundationHtml;
                        html += '&lt;/div&gt;';
                        wrap.innerHTML = html;
                        positionSpine();
                    }

                    // Stretch the spine from the middle of the committee box to the middle of the last box (foundations, else last zone)
                    function positionSpine(){
                        var frame = document.querySelector('.gov-frame');
                        var spine = document.getElementById('govSpine');
                        var banner = document.querySelector('.gov-frame .banner');
                        if (!frame || !spine || !banner) return;
                        var ends = document.querySelectorAll('.gov-frame .foundation, .gov-frame .zone-band');
                        var last = ends.length ? ends[ends.length - 1] : null;
                        if (!last) { spine.style.display = 'none'; return; }
                        var f = frame.getBoundingClientRect(), b = banner.getBoundingClientRect(), l = last.getBoundingClientRect();
                        var top = (b.top + b.height / 2) - f.top;
                        var bottom = (l.top + l.height / 2) - f.top;
                        spine.style.top = top + 'px';
                        spine.style.height = Math.max(0, bottom - top) + 'px';
                    }

                    function listRow(label, items, linkIds){
                        var html = '&lt;div class="sb-row"&gt;&lt;div class="sb-label"&gt;' + esc(label) + '&lt;/div&gt;&lt;div class="sb-value"&gt;';
                        if (items &amp;&amp; items.length){
                            html += '&lt;ul class="sb-list"&gt;';
                            items.forEach(function(it, i){
                                if (linkIds) html += '&lt;li class="link" onclick="openActor(\'' + linkIds[i] + '\')"&gt;' + esc(it) + '&lt;/li&gt;';
                                else html += '&lt;li&gt;' + esc(it) + '&lt;/li&gt;';
                            });
                            html += '&lt;/ul&gt;';
                        } else html += '&lt;span class="sb-empty"&gt;None&lt;/span&gt;';
                        return html + '&lt;/div&gt;&lt;/div&gt;';
                    }

                    function openActor(id){
                        var a = BY_ID[id];
                        if (!a) return;
                        var kicker = (id === ROOT_ID) ? 'Steering Committee' : (isZone(a) ? (isFoundation(a) ? 'Foundation Architecture Zone' : 'Architecture Zone') : 'Governance Group');
                        var html = '&lt;div class="sb-kicker"&gt;' + kicker + '&lt;/div&gt;';
                        html += '&lt;h2 class="sb-title"&gt;' + esc(a.name) + '&lt;/h2&gt;';
                        // Edit button: opens the Group Actors editor for this group
                        var editUrl = 'report?XML=reportXML.xml&amp;PMA=' + encodeURIComponent(a.id)
                            + '&amp;cl=en-gb&amp;XSL=ess_editor.xsl&amp;LABEL=' + encodeURIComponent('Group Actors')
                            + '&amp;EDITOR=store_208_Class30009&amp;SECTION=';
                        html += '&lt;div class="sb-btns"&gt;&lt;a class="sb-edit-btn" href="' + editUrl + '" target="_blank" rel="noopener"&gt;&#9998; Edit&lt;/a&gt;';
                        // External reference links: one button per link, labelled with the link name
                        (a.links || []).forEach(function(l){
                            html += '&lt;a class="sb-edit-btn sb-link-btn" href="' + esc(l.url) + '" target="_blank" rel="noopener"&gt;&#128279; ' + esc(l.name || 'External link') + '&lt;/a&gt;';
                        });
                        html += '&lt;/div&gt;';
                        html += '&lt;div class="sb-row"&gt;&lt;div class="sb-label"&gt;Maturity (group status)&lt;/div&gt;&lt;div class="sb-value sb-status"&gt;'
                            + (a.status ? dot(a) + esc(a.status) : '&lt;span class="sb-empty"&gt;Not set&lt;/span&gt;') + '&lt;/div&gt;&lt;/div&gt;';
                        html += '&lt;div class="sb-row"&gt;&lt;div class="sb-label"&gt;Description&lt;/div&gt;&lt;div class="sb-value"&gt;' + (a.description ? esc(zoneDesc(a)) : '&lt;span class="sb-empty"&gt;Not set&lt;/span&gt;') + '&lt;/div&gt;&lt;/div&gt;';
                        var parents = (a.parents || []).map(function(p){ return BY_ID[p]; }).filter(Boolean);
                        if (parents.length) html += listRow('Reports to', parents.map(function(p){ return p.name; }), parents.map(function(p){ return p.id; }));
                        var kids = kidsOf(a);
                        if (kids.length) html += listRow('Groups within', kids.map(function(k){ return k.name; }), kids.map(function(k){ return k.id; }));
                        html += listRow('Roles', a.roles);
                        html += listRow('Stakeholders', a.stakeholders);
                        document.getElementById('sidebarContent').innerHTML = html;
                        document.getElementById('sidebar').classList.add('open');
                        document.getElementById('sbOverlay').classList.add('open');
                    }
                    function closeSidebar(){
                        document.getElementById('sidebar').classList.remove('open');
                        document.getElementById('sbOverlay').classList.remove('open');
                    }

                    $(document).ready(function(){
                        console.log('Governance actors:', ACTORS);
                        render();
                        window.addEventListener('resize', positionSpine);
                        window.addEventListener('load', positionSpine);
                        document.addEventListener('keydown', function(e){ if (e.key === 'Escape') closeSidebar(); });
                    });
                </script>
            </head>
            <body>
                <xsl:call-template name="Heading"/>
                <div class="view-wrapper">
                    <h1>UCL Architecture Governance</h1>
                    <p class="subtitle">The Architecture Steering Committee and, for each architecture zone, the group that decides and its working groups and forums. Click any box for details.</p>
                    <div id="govRoot"><p>Loading...</p></div>
                </div>
                <div class="sb-overlay" id="sbOverlay" onclick="closeSidebar()"></div>
                <div class="sidebar" id="sidebar">
                    <button class="sb-close" onclick="closeSidebar()">&#215;</button>
                    <div id="sidebarContent"></div>
                </div>
                <xsl:call-template name="Footer"/>
            </body>
        </html>
    </xsl:template>
</xsl:stylesheet>
