<?xml version="1.0" encoding="UTF-8"?>
<!-- UCL Digital Strategy roadmap: one page per Roadmap, listing its strategic plans with priority, what each
     delivers, business objectives, a 2025/26-2031/32 timeline, total cost and the strategic (SR) risks it reduces. -->
<xsl:stylesheet version="2.0" xpath-default-namespace="http://protege.stanford.edu/xml" xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:pro="http://protege.stanford.edu/xml" xmlns:eas="http://www.enterprise-architecture.org/essential" xmlns:xs="http://www.w3.org/2001/XMLSchema">
    <xsl:output method="html" omit-xml-declaration="yes" indent="yes"/>

    <!-- ===== Model variables ===== -->
    <xsl:variable name="allPlans" select="/node()/simple_instance[type='Enterprise_Strategic_Plan']"/>
    <xsl:variable name="allRoadmaps" select="/node()/simple_instance[type='Roadmap']"/>
    <xsl:variable name="allObjectives" select="/node()/simple_instance[type=('Business_Objective','Information_Architecture_Objective','Technology_Architecture_Objective','Application_Architecture_Objective')]"/>
    <xsl:variable name="allStatuses" select="/node()/simple_instance[type='Planning_Status']"/>
    <xsl:variable name="allRisks" select="/node()/simple_instance[type='Risk']"/>
    <!-- Top-level strategic risks are the SR risks that do not lead to another risk (e.g. 'SR-01 – Cyber Security') -->
    <xsl:variable name="srRisks" select="$allRisks[starts-with(own_slot_value[slot_reference='name']/value,'SR')][not(normalize-space(own_slot_value[slot_reference='risk_leads_to']/value[1])!='')]"/>
    <xsl:variable name="allPMCats" select="/node()/simple_instance[type='Performance_Measure_Category']"/>
    <xsl:variable name="priorityCat" select="$allPMCats[own_slot_value[slot_reference='name']/value='Priority']"/>
    <xsl:key name="instByName" match="/node()/simple_instance" use="name"/>
    <xsl:key name="costByElement" match="/node()/simple_instance[type='Cost']" use="own_slot_value[slot_reference='cost_for_elements']/value"/>
    <xsl:key name="p2eByPlan" match="/node()/simple_instance[type='PLAN_TO_ELEMENT_RELATION']" use="own_slot_value[slot_reference='plan_to_element_plan']/value"/>
    <xsl:key name="objByPlan" match="/node()/simple_instance[type=('Business_Objective','Information_Architecture_Objective','Technology_Architecture_Objective','Application_Architecture_Objective')]" use="own_slot_value[slot_reference='objective_supported_by_strategic_plan']/value"/>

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

    <!-- The top-level SR risk a risk belongs to: itself if it is top-level, otherwise what it leads to (up to two steps) -->
    <xsl:function name="eas:topRisk">
        <xsl:param name="risk"/>
        <xsl:variable name="up1" select="$allRisks[name = $risk/own_slot_value[slot_reference='risk_leads_to']/value]"/>
        <xsl:variable name="up2" select="$allRisks[name = $up1/own_slot_value[slot_reference='risk_leads_to']/value]"/>
        <xsl:sequence select="(($risk, $up1, $up2)[name = $srRisks/name])[1]"/>
    </xsl:function>

    <xsl:template match="/">
        <html>
            <head>
                <meta charset="UTF-8"/>
                <title>UCL Digital Strategy roadmap</title>
                <style>
                    @import url('https://fonts.googleapis.com/css2?family=DM+Sans:ital,opsz,wght@0,9..40,100..1000;1,9..40,100..1000&amp;display=swap');
                    :root{--p800:#361A54;--p600:#6023C0;--p400:#993AFF;--p200:#DDBDFF;--p50:#F5F0FF;--g100:#F3F4F6;--g200:#E5E7EB;--g400:#9CA3AF;--g500:#6B7280;--g700:#374151;--g900:#111827;--today:#E0457B;}
                    *{margin:0;padding:0;box-sizing:border-box;}
                    body{font-family:'DM Sans',sans-serif;background:#fff;color:var(--g900);padding:24px;}
                    .page{max-width:1800px;margin:0 auto;}
                    .rm-nav{display:flex;gap:8px;flex-wrap:wrap;margin-bottom:18px;border-bottom:2px solid var(--g200);}
                    .rm-nav a{padding:8px 16px;font-size:0.85rem;font-weight:600;color:var(--g500);cursor:pointer;border-bottom:3px solid transparent;}
                    .rm-nav a:hover{color:var(--p600);}
                    .rm-nav a.active{color:var(--p800);border-bottom-color:var(--p600);}
                    .head{display:flex;justify-content:space-between;align-items:flex-start;gap:24px;margin-bottom:10px;}
                    .head h1{font-size:1.6rem;font-weight:800;color:var(--p800);}
                    .head .sub{font-size:0.8rem;color:var(--g500);margin-top:4px;}
                    .stats{display:flex;gap:28px;}
                    .stat .n{font-size:1.5rem;font-weight:800;color:var(--p800);line-height:1;}
                    .stat .l{font-size:0.72rem;color:var(--g500);margin-top:3px;}
                    .key{display:flex;flex-wrap:wrap;gap:18px;align-items:center;font-size:0.72rem;color:var(--g700);margin:8px 0 14px 0;}
                    .key span{display:inline-flex;align-items:center;gap:6px;}
                    .k-dash{width:34px;height:10px;border:1.5px dashed var(--g400);border-radius:3px;}
                    .k-today{width:2px;height:14px;background:var(--today);}
                    .k-dot{width:10px;height:10px;border-radius:50%;background:var(--p800);}
                    /* grid: initiative | delivers | objectives | 7 years | cost | risks */
                    .grid{display:grid;align-items:stretch;}
                    .hdr{font-size:0.72rem;font-weight:700;color:var(--g700);padding:6px 6px;border-bottom:2px solid var(--p800);display:flex;align-items:flex-end;}
                    .hdr.yr{justify-content:center;}
                    .hdr.risk{writing-mode:vertical-rl;transform:rotate(180deg);align-items:center;justify-content:flex-start;padding:6px 2px;font-weight:600;min-height:120px;white-space:nowrap;}
                    .hdr.risk small{color:var(--g500);font-weight:500;}
                    .lane{grid-column:1 / -1;font-size:0.85rem;font-weight:700;color:var(--p800);padding:7px 10px;margin-top:6px;border-left:4px solid;}
                    .cell{padding:9px 8px;border-bottom:1px solid var(--g200);font-size:0.78rem;line-height:1.4;}
                    .c-init{display:flex;gap:10px;align-items:flex-start;cursor:pointer;}
                    .c-init:hover .pname{text-decoration:underline;}
                    .pref{display:flex;flex-direction:column;align-items:center;gap:3px;flex-shrink:0;width:34px;font-size:0.66rem;color:var(--g500);font-weight:600;}
                    .pbadge{border:1.5px solid var(--p800);color:var(--p800);border-radius:4px;padding:0 4px;font-size:0.66rem;font-weight:800;}
                    .pbadge.nn{background:var(--p800);color:#fff;}
                    .pname{font-weight:700;font-size:0.86rem;color:var(--g900);}
                    .c-obj ul{padding-left:14px;}
                    .c-obj li{margin-bottom:3px;}
                    .muted{color:var(--g400);font-style:italic;}
                    .c-tl{position:relative;grid-column:span 7;border-bottom:1px solid var(--g200);}
                    .tl-cols{position:absolute;inset:0;display:grid;grid-template-columns:repeat(7,1fr);pointer-events:none;}
                    .tl-cols div:nth-child(odd){background:rgba(54,26,84,0.035);}
                    .bar{position:absolute;top:50%;height:16px;transform:translateY(-50%);border-radius:3px;}
                    .bar.unfunded{background:transparent !important;border:1.5px dashed var(--g400);}
                    .today{position:absolute;top:0;bottom:0;width:2px;background:var(--today);z-index:3;}
                    .c-cost{font-weight:800;font-size:0.9rem;text-align:center;display:flex;align-items:center;justify-content:center;}
                    .c-risk{display:flex;align-items:center;justify-content:center;padding:0;border-left:1px solid var(--g200);}
                    .rdot{width:11px;height:11px;border-radius:50%;}
                    .foot{display:grid;align-items:end;margin-top:10px;border-top:2px solid var(--p800);padding-top:10px;}
                    .foot .lbl{font-size:0.78rem;font-weight:700;color:var(--p800);}
                    .foot .lbl small{display:block;font-weight:400;color:var(--g500);}
                    .spend{display:flex;flex-direction:column;align-items:center;justify-content:flex-end;height:70px;}
                    .spend .b{width:60%;background:var(--p800);border-radius:2px 2px 0 0;}
                    .spend .v{font-size:0.68rem;color:var(--g700);margin-top:3px;}
                    .rcount{text-align:center;font-weight:800;font-size:0.95rem;color:var(--p800);}
                    .rcount.zero{color:#E0457B;}
                    .no-data{padding:24px;color:var(--g500);}
                </style>
            </head>
            <body>
                <div class="page">
                    <nav class="rm-nav" id="rmNav"></nav>
                    <div id="rmPage"><p>Loading...</p></div>
                </div>

                <script type="text/javascript">
                    // ---- Roadmaps ----
                    var ROADMAPS = [<xsl:for-each select="$allRoadmaps">
                        <xsl:sort select="own_slot_value[slot_reference='name']/value"/>
                        {"id":"<xsl:value-of select="eas:jsonText(string(name))"/>","name":"<xsl:value-of select="eas:jsonText(string(own_slot_value[slot_reference='name']/value[1]))"/>"}<xsl:if test="not(position()=last())">,</xsl:if>
                    </xsl:for-each>];

                    // ---- Top-level strategic risks (columns) ----
                    var SR_RISKS = [<xsl:for-each select="$srRisks">
                        <xsl:sort select="own_slot_value[slot_reference='name']/value"/>
                        {"id":"<xsl:value-of select="eas:jsonText(string(name))"/>","name":"<xsl:value-of select="eas:jsonText(string(own_slot_value[slot_reference='name']/value[1]))"/>"}<xsl:if test="not(position()=last())">,</xsl:if>
                    </xsl:for-each>];

                    // ---- Strategic plans ----
                    var PLANS = [<xsl:for-each select="$allPlans">
                        <xsl:variable name="p" select="current()"/>
                        <xsl:variable name="rmIds" select="$p/own_slot_value[slot_reference='strategic_plan_in_roadmaps']/value | $allRoadmaps[own_slot_value[slot_reference='roadmap_strategic_plans']/value = $p/name]/name"/>
                        <xsl:variable name="status" select="$allStatuses[name = $p/own_slot_value[slot_reference='strategic_plan_status']/value][1]"/>
                        <xsl:variable name="objs" select="$allObjectives[name = $p/own_slot_value[slot_reference='strategic_plan_supports_objective']/value] | key('objByPlan', $p/name)"/>
                        <xsl:variable name="parents" select="$allPlans[name = $p/own_slot_value[slot_reference='supports_strategic_plan']/value]"/>
                        <xsl:variable name="costs" select="key('costByElement', $p/name) | key('instByName', $p/own_slot_value[slot_reference='costs_for_element']/value)[type='Cost']"/>
                        <xsl:variable name="comps" select="key('instByName', $costs/own_slot_value[slot_reference='cost_components']/value)"/>
                        <xsl:variable name="p2es" select="key('p2eByPlan', $p/name) | key('instByName', $p/own_slot_value[slot_reference='strategic_plan_for_elements']/value)[type='PLAN_TO_ELEMENT_RELATION']"/>
                        <xsl:variable name="linkedRisks" select="$allRisks[name = $p2es/own_slot_value[slot_reference='plan_to_element_ea_element']/value]"/>
                        <xsl:variable name="topRisks" select="for $r in $linkedRisks return eas:topRisk($r)"/>
                        <xsl:variable name="prioPM" select="key('instByName', $p/own_slot_value[slot_reference='performance_measures']/value)[own_slot_value[slot_reference='pm_category']/value = $priorityCat/name][1]"/>
                        <xsl:variable name="prioVal" select="key('instByName', $prioPM/own_slot_value[slot_reference='pm_performance_value']/value)[1]"/>
                        {
                        "id":"<xsl:value-of select="eas:jsonText(string($p/name))"/>",
                        "ref":"<xsl:value-of select="eas:jsonText(string($p/own_slot_value[slot_reference='ea_reference']/value[1]))"/>",
                        "name":"<xsl:value-of select="eas:jsonText(string($p/own_slot_value[slot_reference='name']/value[1]))"/>",
                        "short":"<xsl:value-of select="eas:jsonText(string($p/own_slot_value[slot_reference='short_name']/value[1]))"/>",
                        "delivers":"<xsl:value-of select="eas:jsonText(string($p/own_slot_value[slot_reference='short_description']/value[1]))"/>",
                        "status":"<xsl:value-of select="eas:jsonText(string(($status/own_slot_value[slot_reference='enumeration_value']/value, $status/own_slot_value[slot_reference='name']/value)[1]))"/>",
                        "priority":"<xsl:value-of select="eas:jsonText(string(($prioVal/own_slot_value[slot_reference='service_quality_value_value']/value, $prioVal/own_slot_value[slot_reference='name']/value)[1]))"/>",
                        "start":"<xsl:value-of select="eas:jsonText(string($p/own_slot_value[slot_reference='strategic_plan_valid_from_date_iso_8601']/value[1]))"/>",
                        "end":"<xsl:value-of select="eas:jsonText(string($p/own_slot_value[slot_reference='strategic_plan_valid_to_date_iso_8601']/value[1]))"/>",
                        "roadmaps":[<xsl:for-each select="distinct-values($rmIds)">"<xsl:value-of select="eas:jsonText(.)"/>"<xsl:if test="not(position()=last())">,</xsl:if></xsl:for-each>],
                        "lane":"<xsl:value-of select="eas:jsonText(string(($parents/own_slot_value[slot_reference='short_name']/value[normalize-space(.)!=''], $parents/own_slot_value[slot_reference='name']/value)[1]))"/>",
                        "objectives":[<xsl:for-each select="$objs"><xsl:sort select="own_slot_value[slot_reference='name']/value"/>"<xsl:value-of select="eas:jsonText(string(own_slot_value[slot_reference='name']/value[1]))"/>"<xsl:if test="not(position()=last())">,</xsl:if></xsl:for-each>],
                        "costs":[<xsl:for-each select="$comps">{"amount":<xsl:value-of select="if (string(number(own_slot_value[slot_reference='cc_cost_amount']/value[1])) = 'NaN') then 0 else number(own_slot_value[slot_reference='cc_cost_amount']/value[1])"/>,"start":"<xsl:value-of select="eas:jsonText(string(own_slot_value[slot_reference='cc_cost_start_date_iso_8601']/value[1]))"/>"}<xsl:if test="not(position()=last())">,</xsl:if></xsl:for-each>],
                        "risks":[<xsl:for-each select="distinct-values($topRisks/name)">"<xsl:value-of select="eas:jsonText(.)"/>"<xsl:if test="not(position()=last())">,</xsl:if></xsl:for-each>]
                        }<xsl:if test="not(position()=last())">,</xsl:if>
                    </xsl:for-each>];

                    // ---- Settings ----
                    var YEARS=['2025/26','2026/27','2027/28','2028/29','2029/30','2030/31','2031/32'];
                    var WIN_START=Date.UTC(2025,7,1), WIN_END=Date.UTC(2032,6,31);
                    var LANE_COLOURS=['#7A1E48','#1E3A9E','#0F4D45','#E8763A','#5B2A87','#0E7490','#B45309','#475569'];
                    var LANE_TINTS=['#F7E9F0','#E6ECFA','#E2EFEC','#FCEBDD','#EFE6F7','#E0F2F5','#FAEEDC','#EEF0F3'];
                    var NO_LANE='Other initiatives';
                    var activeRoadmap=null;

                    // ---- Helpers ----
                    function esc(s){ if(s===null||s===undefined) return ''; return String(s).replace(/&amp;/g,'&amp;amp;').replace(/&lt;/g,'&amp;lt;').replace(/&gt;/g,'&amp;gt;').replace(/"/g,'&amp;quot;'); }
                    function parseD(s){ var m=/^(\d{4})-(\d{2})-(\d{2})/.exec(s||''); return m?Date.UTC(+m[1],+m[2]-1,+m[3]):null; }
                    function pctOf(d){ return Math.max(0,Math.min(100,(d-WIN_START)/(WIN_END-WIN_START)*100)); }
                    function money(n){
                        if(!n) return '£0';
                        if(n&gt;=1e6){ var m=n/1e6; return '£'+(m&gt;=10?Math.round(m*10)/10:Math.round(m*10)/10)+'m'; }
                        if(n&gt;=1e3) return '£'+Math.round(n/1e3)+'k';
                        return '£'+Math.round(n);
                    }
                    // Financial year index (0 = 2025/26) for a date; years run 1 Aug - 31 Jul
                    function fyIndex(d){ var dt=new Date(d); var y=dt.getUTCFullYear()-(dt.getUTCMonth()&lt;7?1:0); return y-2025; }
                    function planLabel(p){ return p.short || p.name.replace(/^\[[^\]]*\]\s*/,''); }
                    function totalCost(p){ return (p.costs||[]).reduce(function(a,c){ return a+(c.amount||0); },0); }
                    function priorityRank(p){
                        var v=String(p.priority||'');
                        if(/non-?negotiable/i.test(v)) return 0;
                        var m=/P\s*(\d+)/i.exec(v); return m?parseInt(m[1],10):99;
                    }
                    function priorityBadge(p){
                        var v=String(p.priority||'');
                        if(!v) return '';
                        if(/non-?negotiable/i.test(v)) return '&lt;span class="pbadge nn" title="Non-negotiable"&gt;NN&lt;/span&gt;';
                        var m=/P\s*(\d+)/i.exec(v);
                        return '&lt;span class="pbadge" title="'+esc(v)+'"&gt;'+(m?'P'+m[1]:esc(v))+'&lt;/span&gt;';
                    }
                    // Risk code and short label from a name like "SR-01 – Cyber Security" or "SR10 – Artificial Intelligence"
                    function riskCode(r){ var m=/^(SR-?\s*\d+)/i.exec(r.name); return m?m[1].replace(/\s+/g,''):r.name; }
                    function riskLabel(r){ var parts=r.name.split(/\s+[\u2013\u2014-]\s+/); return parts.length&gt;1?parts.slice(1).join(' - '):r.name; }

                    // A plan is shown if it has a start date, overlaps DSP 25-32, and is not in an "outside DSP" status
                    function inScope(p){
                        if(/outside\s+dsp/i.test(p.status||'')) return false;
                        var s=parseD(p.start); if(s===null) return false;
                        var e=parseD(p.end); if(e===null) e=s;
                        return e&gt;=WIN_START &amp;&amp; s&lt;=WIN_END;
                    }

                    function summaryUrl(id){
                        return 'report?XML=reportXML.xml&amp;PMA='+encodeURIComponent(id)+'&amp;cl=en-gb&amp;XSL='+encodeURIComponent('user/ucl_strategic_plan_summary.xsl')
                            +'&amp;PAGEXSL=&amp;LABEL='+encodeURIComponent('Strategic Plan Summary -'+id+'Link')+'&amp;essscope='+encodeURIComponent('W10%3D');
                    }

                    // ---- Render one roadmap ----
                    function renderRoadmap(rm){
                        var inRm=PLANS.filter(function(p){ return p.roadmaps.indexOf(rm.id)!==-1; });
                        var plans=inRm.filter(inScope);
                        var excluded=inRm.length-plans.length;
                        var cols='minmax(220px,1.4fr) minmax(220px,1.5fr) minmax(220px,1.5fr) repeat(7,minmax(54px,0.55fr)) 84px repeat('+SR_RISKS.length+',26px)';

                        // lanes: the parent plan each plan supports; plans with none go last
                        var lanes={}, laneNames=[];
                        plans.forEach(function(p){ var l=p.lane||NO_LANE; if(!lanes[l]){ lanes[l]=[]; laneNames.push(l); } lanes[l].push(p); });
                        laneNames.sort(function(a,b){ if((a===NO_LANE)!==(b===NO_LANE)) return a===NO_LANE?1:-1; return a.localeCompare(b); });

                        var total=plans.reduce(function(a,p){ return a+totalCost(p); },0);
                        var unfunded=plans.filter(function(p){ return totalCost(p)===0; }).length;
                        var today=Date.now();
                        var todayLabel=new Date(today).toLocaleDateString('en-GB',{month:'short',year:'numeric'});

                        var html='&lt;div class="head"&gt;&lt;div&gt;&lt;h1&gt;'+esc(rm.name)+' \u2014 Digital Strategy roadmap&lt;/h1&gt;'
                            +'&lt;div class="sub"&gt;2025/26 \u2013 2031/32 (financial years, Aug\u2013Jul) \u00b7 lanes group initiatives by the plan they support'
                            +(excluded?' \u00b7 excludes '+excluded+' plan'+(excluded===1?'':'s')+' outside DSP 25\u201332':'')+'&lt;/div&gt;&lt;/div&gt;'
                            +'&lt;div class="stats"&gt;&lt;div class="stat"&gt;&lt;div class="n"&gt;'+plans.length+'&lt;/div&gt;&lt;div class="l"&gt;initiatives&lt;/div&gt;&lt;/div&gt;'
                            +'&lt;div class="stat"&gt;&lt;div class="n"&gt;'+money(total)+'&lt;/div&gt;&lt;div class="l"&gt;total cost&lt;/div&gt;&lt;/div&gt;'
                            +'&lt;div class="stat"&gt;&lt;div class="n"&gt;'+unfunded+'&lt;/div&gt;&lt;div class="l"&gt;no funding confirmed&lt;/div&gt;&lt;/div&gt;&lt;/div&gt;&lt;/div&gt;';
                        html+='&lt;div class="key"&gt;&lt;span&gt;&lt;i class="k-dash"&gt;&lt;/i&gt;dashed bar = no funding confirmed&lt;/span&gt;&lt;span&gt;&lt;i class="k-today"&gt;&lt;/i&gt;today ('+esc(todayLabel)+')&lt;/span&gt;'
                            +'&lt;span&gt;&lt;span class="pbadge nn"&gt;NN&lt;/span&gt;non-negotiable&lt;/span&gt;&lt;span&gt;&lt;span class="pbadge"&gt;P1&lt;/span&gt;DSP priority rank&lt;/span&gt;'
                            +'&lt;span&gt;&lt;i class="k-dot"&gt;&lt;/i&gt;initiative reduces this institutional risk&lt;/span&gt;&lt;/div&gt;';

                        if(!plans.length) return html+'&lt;div class="no-data"&gt;No strategic plans in this roadmap fall within DSP 25\u201332.&lt;/div&gt;';

                        // header row
                        html+='&lt;div class="grid" style="grid-template-columns:'+cols+';"&gt;';
                        html+='&lt;div class="hdr"&gt;Initiative&lt;/div&gt;&lt;div class="hdr"&gt;What it delivers&lt;/div&gt;&lt;div class="hdr"&gt;Business objectives&lt;/div&gt;';
                        YEARS.forEach(function(y){ html+='&lt;div class="hdr yr"&gt;'+y+'&lt;/div&gt;'; });
                        html+='&lt;div class="hdr yr"&gt;Total cost&lt;/div&gt;';
                        SR_RISKS.forEach(function(r){ html+='&lt;div class="hdr risk" title="'+esc(r.name)+'"&gt;'+esc(riskLabel(r))+' &lt;small&gt;'+esc(riskCode(r))+'&lt;/small&gt;&lt;/div&gt;'; });

                        var todayPct=(today&gt;=WIN_START &amp;&amp; today&lt;=WIN_END)?pctOf(today):null;
                        laneNames.forEach(function(ln,li){
                            var col=LANE_COLOURS[li%LANE_COLOURS.length], tint=LANE_TINTS[li%LANE_TINTS.length];
                            if(ln===NO_LANE){ col='#6B7280'; tint='#F3F4F6'; }
                            html+='&lt;div class="lane" style="border-color:'+col+';background:'+tint+';"&gt;'+esc(ln)+'&lt;/div&gt;';
                            lanes[ln].sort(function(a,b){ return (priorityRank(a)-priorityRank(b)) || String(a.ref).localeCompare(String(b.ref),undefined,{numeric:true}); });
                            lanes[ln].forEach(function(p){
                                var cost=totalCost(p);
                                html+='&lt;div class="cell c-init" onclick="window.open(\''+summaryUrl(p.id)+'\',\'_blank\')" title="Open the plan summary"&gt;'
                                    +'&lt;div class="pref"&gt;'+esc(p.ref)+priorityBadge(p)+'&lt;/div&gt;&lt;div class="pname"&gt;'+esc(planLabel(p))+'&lt;/div&gt;&lt;/div&gt;';
                                html+='&lt;div class="cell"&gt;'+(p.delivers?esc(p.delivers):'&lt;span class="muted"&gt;Not set&lt;/span&gt;')+'&lt;/div&gt;';
                                html+='&lt;div class="cell c-obj"&gt;'+(p.objectives.length?(p.objectives.length===1?esc(p.objectives[0]):'&lt;ul&gt;'+p.objectives.map(function(o){ return '&lt;li&gt;'+esc(o)+'&lt;/li&gt;'; }).join('')+'&lt;/ul&gt;'):'&lt;span class="muted"&gt;None linked&lt;/span&gt;')+'&lt;/div&gt;';
                                // timeline bar
                                var s=parseD(p.start), e=parseD(p.end); if(e===null) e=s;
                                var left=pctOf(s), width=Math.max(pctOf(e)-left,0.8);
                                html+='&lt;div class="c-tl"&gt;&lt;div class="tl-cols"&gt;'+YEARS.map(function(){ return '&lt;div&gt;&lt;/div&gt;'; }).join('')+'&lt;/div&gt;'
                                    +'&lt;div class="bar'+(cost===0?' unfunded':'')+'" style="left:'+left.toFixed(2)+'%;width:'+width.toFixed(2)+'%;background:'+col+';" title="'+esc(p.start)+' to '+esc(p.end)+'"&gt;&lt;/div&gt;'
                                    +(todayPct!==null?'&lt;div class="today" style="left:'+todayPct.toFixed(2)+'%;"&gt;&lt;/div&gt;':'')+'&lt;/div&gt;';
                                html+='&lt;div class="cell c-cost"&gt;'+money(cost)+'&lt;/div&gt;';
                                SR_RISKS.forEach(function(r){
                                    html+='&lt;div class="cell c-risk"&gt;'+(p.risks.indexOf(r.id)!==-1?'&lt;span class="rdot" style="background:'+col+';" title="Reduces '+esc(r.name)+'"&gt;&lt;/span&gt;':'')+'&lt;/div&gt;';
                                });
                            });
                        });
                        html+='&lt;/div&gt;';

                        // footer: indicative annual spend and how many initiatives reduce each risk
                        var spend=YEARS.map(function(){ return 0; });
                        plans.forEach(function(p){
                            (p.costs||[]).forEach(function(c){
                                if(!c.amount) return;
                                var d=parseD(c.start);
                                if(d===null){ // no date on the component: spread it evenly across the plan's years
                                    var s=parseD(p.start), e=parseD(p.end)||s, a=Math.max(0,fyIndex(s)), b=Math.min(6,fyIndex(e));
                                    for(var i=a;i&lt;=b;i++) spend[i]+=c.amount/(b-a+1);
                                    return;
                                }
                                var i=fyIndex(d); if(i&gt;=0 &amp;&amp; i&lt;7) spend[i]+=c.amount;
                            });
                        });
                        var maxSpend=Math.max.apply(null,spend.concat([1]));
                        html+='&lt;div class="foot" style="grid-template-columns:'+cols+';"&gt;';
                        html+='&lt;div class="lbl" style="grid-column:span 3;"&gt;Indicative annual spend&lt;small&gt;From each initiative\u2019s costs by financial year&lt;/small&gt;&lt;/div&gt;';
                        spend.forEach(function(v){ html+='&lt;div class="spend"&gt;&lt;div class="b" style="height:'+Math.max(2,Math.round(v/maxSpend*52))+'px;"&gt;&lt;/div&gt;&lt;div class="v"&gt;'+money(v)+'&lt;/div&gt;&lt;/div&gt;'; });
                        html+='&lt;div class="lbl" style="font-size:0.66rem;text-align:center;align-self:center;"&gt;Initiatives reducing each risk \u2192&lt;/div&gt;';
                        SR_RISKS.forEach(function(r){
                            var n=plans.filter(function(p){ return p.risks.indexOf(r.id)!==-1; }).length;
                            html+='&lt;div class="rcount'+(n?'':' zero')+'"&gt;'+n+'&lt;/div&gt;';
                        });
                        html+='&lt;/div&gt;';
                        return html;
                    }

                    function showRoadmap(id){
                        activeRoadmap=id;
                        var rm=ROADMAPS.filter(function(r){ return r.id===id; })[0];
                        document.getElementById('rmPage').innerHTML=rm?renderRoadmap(rm):'&lt;div class="no-data"&gt;Roadmap not found.&lt;/div&gt;';
                        var links=document.querySelectorAll('#rmNav a');
                        for(var i=0;i&lt;links.length;i++) links[i].classList.toggle('active', links[i].getAttribute('data-id')===id);
                    }

                    document.addEventListener('DOMContentLoaded', function(){
                        // Only roadmaps that contain at least one plan get a tab
                        var used=ROADMAPS.filter(function(rm){ return PLANS.some(function(p){ return p.roadmaps.indexOf(rm.id)!==-1; }); });
                        document.getElementById('rmNav').innerHTML=used.map(function(rm){ return '&lt;a data-id="'+esc(rm.id)+'" onclick="showRoadmap(\''+rm.id+'\')"&gt;'+esc(rm.name)+'&lt;/a&gt;'; }).join('');
                        if(used.length) showRoadmap(used[0].id); else document.getElementById('rmPage').innerHTML='&lt;div class="no-data"&gt;No roadmaps contain strategic plans.&lt;/div&gt;';
                    });
                </script>
            </body>
        </html>
    </xsl:template>
</xsl:stylesheet>
