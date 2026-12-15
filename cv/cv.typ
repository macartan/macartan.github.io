// Some definitions presupposed by pandoc's typst output.
#let blockquote(body) = [
  #set text( size: 0.92em )
  #block(inset: (left: 1.5em, top: 0.2em, bottom: 0.2em))[#body]
]

#let horizontalrule = line(start: (25%,0%), end: (75%,0%))

#let endnote(num, contents) = [
  #stack(dir: ltr, spacing: 3pt, super[#num], contents)
]

#show terms: it => {
  it.children
    .map(child => [
      #strong[#child.term]
      #block(inset: (left: 1.5em, top: -0.4em))[#child.description]
      ])
    .join()
}

// Some quarto-specific definitions.

#show raw.where(block: true): set block(
    fill: luma(230),
    width: 100%,
    inset: 8pt,
    radius: 2pt
  )

#let block_with_new_content(old_block, new_content) = {
  let d = (:)
  let fields = old_block.fields()
  fields.remove("body")
  if fields.at("below", default: none) != none {
    // TODO: this is a hack because below is a "synthesized element"
    // according to the experts in the typst discord...
    fields.below = fields.below.abs
  }
  return block.with(..fields)(new_content)
}

#let empty(v) = {
  if type(v) == str {
    // two dollar signs here because we're technically inside
    // a Pandoc template :grimace:
    v.matches(regex("^\\s*$")).at(0, default: none) != none
  } else if type(v) == content {
    if v.at("text", default: none) != none {
      return empty(v.text)
    }
    for child in v.at("children", default: ()) {
      if not empty(child) {
        return false
      }
    }
    return true
  }

}

// Subfloats
// This is a technique that we adapted from https://github.com/tingerrr/subpar/
#let quartosubfloatcounter = counter("quartosubfloatcounter")

#let quarto_super(
  kind: str,
  caption: none,
  label: none,
  supplement: str,
  position: none,
  subrefnumbering: "1a",
  subcapnumbering: "(a)",
  body,
) = {
  context {
    let figcounter = counter(figure.where(kind: kind))
    let n-super = figcounter.get().first() + 1
    set figure.caption(position: position)
    [#figure(
      kind: kind,
      supplement: supplement,
      caption: caption,
      {
        show figure.where(kind: kind): set figure(numbering: _ => numbering(subrefnumbering, n-super, quartosubfloatcounter.get().first() + 1))
        show figure.where(kind: kind): set figure.caption(position: position)

        show figure: it => {
          let num = numbering(subcapnumbering, n-super, quartosubfloatcounter.get().first() + 1)
          show figure.caption: it => {
            num.slice(2) // I don't understand why the numbering contains output that it really shouldn't, but this fixes it shrug?
            [ ]
            it.body
          }

          quartosubfloatcounter.step()
          it
          counter(figure.where(kind: it.kind)).update(n => n - 1)
        }

        quartosubfloatcounter.update(0)
        body
      }
    )#label]
  }
}

// callout rendering
// this is a figure show rule because callouts are crossreferenceable
#show figure: it => {
  if type(it.kind) != str {
    return it
  }
  let kind_match = it.kind.matches(regex("^quarto-callout-(.*)")).at(0, default: none)
  if kind_match == none {
    return it
  }
  let kind = kind_match.captures.at(0, default: "other")
  kind = upper(kind.first()) + kind.slice(1)
  // now we pull apart the callout and reassemble it with the crossref name and counter

  // when we cleanup pandoc's emitted code to avoid spaces this will have to change
  let old_callout = it.body.children.at(1).body.children.at(1)
  let old_title_block = old_callout.body.children.at(0)
  let old_title = old_title_block.body.body.children.at(2)

  // TODO use custom separator if available
  let new_title = if empty(old_title) {
    [#kind #it.counter.display()]
  } else {
    [#kind #it.counter.display(): #old_title]
  }

  let new_title_block = block_with_new_content(
    old_title_block, 
    block_with_new_content(
      old_title_block.body, 
      old_title_block.body.body.children.at(0) +
      old_title_block.body.body.children.at(1) +
      new_title))

  block_with_new_content(old_callout,
    block(below: 0pt, new_title_block) +
    old_callout.body.children.at(1))
}

// 2023-10-09: #fa-icon("fa-info") is not working, so we'll eval "#fa-info()" instead
#let callout(body: [], title: "Callout", background_color: rgb("#dddddd"), icon: none, icon_color: black, body_background_color: white) = {
  block(
    breakable: false, 
    fill: background_color, 
    stroke: (paint: icon_color, thickness: 0.5pt, cap: "round"), 
    width: 100%, 
    radius: 2pt,
    block(
      inset: 1pt,
      width: 100%, 
      below: 0pt, 
      block(
        fill: background_color, 
        width: 100%, 
        inset: 8pt)[#text(icon_color, weight: 900)[#icon] #title]) +
      if(body != []){
        block(
          inset: 1pt, 
          width: 100%, 
          block(fill: body_background_color, width: 100%, inset: 8pt, body))
      }
    )
}



#let article(
  title: none,
  subtitle: none,
  authors: none,
  date: none,
  abstract: none,
  abstract-title: none,
  cols: 1,
  lang: "en",
  region: "US",
  font: "libertinus serif",
  fontsize: 11pt,
  title-size: 1.5em,
  subtitle-size: 1.25em,
  heading-family: "libertinus serif",
  heading-weight: "bold",
  heading-style: "normal",
  heading-color: black,
  heading-line-height: 0.65em,
  sectionnumbering: "1.1",
  toc: false,
  toc_title: none,
  toc_depth: none,
  toc_indent: 1.5em,
  doc,
) = {
  set par(justify: true)
  set text(lang: lang,
           region: region,
           font: font,
           size: fontsize)
  set heading(numbering: sectionnumbering)
  if title != none {
    align(center)[#block(inset: 2em)[
      #set par(leading: heading-line-height)
      #if (heading-family != none or heading-weight != "bold" or heading-style != "normal"
           or heading-color != black) {
        set text(font: heading-family, weight: heading-weight, style: heading-style, fill: heading-color)
        text(size: title-size)[#title]
        if subtitle != none {
          parbreak()
          text(size: subtitle-size)[#subtitle]
        }
      } else {
        text(weight: "bold", size: title-size)[#title]
        if subtitle != none {
          parbreak()
          text(weight: "bold", size: subtitle-size)[#subtitle]
        }
      }
    ]]
  }

  if authors != none {
    let count = authors.len()
    let ncols = calc.min(count, 3)
    grid(
      columns: (1fr,) * ncols,
      row-gutter: 1.5em,
      ..authors.map(author =>
          align(center)[
            #author.name \
            #author.affiliation \
            #author.email
          ]
      )
    )
  }

  if date != none {
    align(center)[#block(inset: 1em)[
      #date
    ]]
  }

  if abstract != none {
    block(inset: 2em)[
    #text(weight: "semibold")[#abstract-title] #h(1em) #abstract
    ]
  }

  if toc {
    let title = if toc_title == none {
      auto
    } else {
      toc_title
    }
    block(above: 0em, below: 2em)[
    #outline(
      title: toc_title,
      depth: toc_depth,
      indent: toc_indent
    );
    ]
  }

  if cols == 1 {
    doc
  } else {
    columns(cols, doc)
  }
}

#set table(
  inset: 6pt,
  stroke: none
)

#set page(
  paper: "a4",
  margin: (x: 1.5cm,y: 1.4cm,),
  numbering: "1",
)

#show: doc => article(
  fontsize: 9pt,
  toc_title: [Table of contents],
  toc_depth: 3,
  cols: 1,
  doc,
)

#set page(footer: context {
  set text(size: 8pt, fill: luma(100))
  align(center)[#datetime.today().display("[day] [month repr:long] [year]")]
})
#show link: set text(fill: rgb("#c45c14"))
#align(center)[
  #text(size: 1.5em)[Macartan Humphreys] \
  #text(size: 1.1em)[Curriculum Vitae]
]
#v(0.6em)
#align(center)[
  E308 Reichpietschufer 50, 10785 Berlin, Germany \
  #link("mailto:macartan.humphreys@wzb.eu")[macartan.humphreys\@wzb.eu] · 
  #link("https://macartan.github.io")[macartan.github.io]
]

= Professional positions
<professional-positions>
== Current
<current>
#strong[2017--] Director #link("https://www.wzb.eu/en/research/political-economy-of-development/institutions-and-political-inequality")[IPI unit];, #link("http://www.wzb.eu")[WZB Berlin Social Science Center] (Berlin)

Honorary Professor (Social Science), #link("https://www.sowi.hu-berlin.de/de/lehrbereiche")[Humboldt University] (Berlin)

Honorary Professor (Political Science), #link("https://www.tcd.ie/political-science/")[Trinity College Dublin] (Dublin)

Honorary Professor (Economics), #link("https://people.tcd.ie/Profile?Username=MAHUMPHR")[Trinity College Dublin] (Dublin)

== Previous
<previous>
#strong[2012--2023] Full Professor (Political Science), #link("https://polisci.columbia.edu/")[Columbia University] (New York, NY)

#strong[2008--2012] Associate Professor (Political Science), Columbia University (New York, NY)

#strong[2003--2008] Assistant Professor (Political Science), Columbia University (New York, NY)

#strong[2002--2003] Scholar, #link("https://academy.wcfia.harvard.edu/")[Harvard Academy for International and Area Studies] (Cambridge, MA)

#strong[2000--2001] Research Fellow, Harvard Center for International Development (Cambridge, MA)

#strong[1994--2002] Various positions and consultancies, #link("https://endatiersmonde.org/")[ENDA Tiers Monde]; #link("https://endatiersmonde.org/")[ENDA Morocco]; World Bank; UNCTAD; Harvard School of Public Health (Senegal, Morocco, Ghana, USA). #link("https://endatiersmonde.org/")[ENDA Dakar] 1994--96; #link("https://endatiersmonde.org/")[ENDA Morocco] 1997; World Bank 1999; UNCTAD 2000; Harvard School of Public Health 2002

= Education
<education>
#strong[2003] Ph.D.~in Government, Harvard University (#link("https://macartan.github.io/assets/pdf/papers/2002_dissertation.pdf")[dissertation])

#strong[2000] M.Phil. in Economics, Oxford University. Medley prize for best M.Phil. #link("https://macartan.github.io/assets/pdf/papers/2000_thesis.pdf")[thesis]

#strong[1998] A.M. in Government, Harvard University

#strong[1994] B.A. in History and Politics, Trinity College Dublin. Double First Class Honors; Gold Medal for Exceptional Merit

#strong[1992--1993] Licence program (Erasmus), Charles de Gaulle Université Lille III

= Awards and distinctions
<awards-and-distinctions>
== Prizes and fellowships (28)
<prizes-and-fellowships-28>
#strong[2026] Margaret Levi Award for the Advancement of Comparative Methodology. APSA Comparative Politics Section (Section 20). Awarded to the EGAP Metaketa Initiative; awarded alongside an incredible collaboration with 146 other PIs

#strong[2024] APSA Experiments Section #link("https://connect.apsanet.org/s42/awards/")[Best Book Award];. with G. Blair and A. Coppock

#strong[2021] APSA Information Technology and Politics Prize. Best Article 2020 (with G. Grossman and G. Sacramone-Lutz)

#strong[2020] APSA Experimental Section #link("https://connect.apsanet.org/s42/awards/")[Best Book Award] (2019). with T. Dunning, G. Grossman, S. Hyde, and C. McIntosh, for #link("https://www.cambridge.org/core/books/information-accountability-and-cumulative-learning/45DD58C16ED29DFFA9D69F0CF740EFB4")[multicountry study of electoral accountability]

#strong[2019] Society for Political Methodology #link("https://www.cambridge.org/core/membership/spm/about-us/awards/statistical-software-award/statistical-software-award-2019")[Statistical Software Award];. with Bicalho, Blair, Cooper, Coppock, Fultz, Medina, Rudkin, and Sonnet, for #link("https://declaredesign.org/")[\[DeclareDesign\](https:\/\/declaredesign.org/)]

#strong[2018] Leibniz Society #link("https://www.stifterverband.org/gesellschaft-braucht-wissenschaft")[Needs Science Prize];. EUR50,000, shared with T. Jentsch (prize money waived)

#strong[2017] Bruce Russett Award. #link("http://journals.sagepub.com/doi/10.1177/0022002717738359")[Article of the Year] in the Journal of Conflict Resolution for 2016 (with P. van der Windt)

#strong[2016] Karl W. Deutsch Visiting Professorship. WZB Berlin

#strong[2015] APSA QMMR Section prize. best submission to the American Political Science Review

#strong[2014] APSA Sage prize. best paper in qualitative methodology (with A. Jacobs)

#strong[2014] APSA Information Technology and Politics Section best paper award. with G. Grossman and G. Sacramone-Lutz

#strong[2011] Trudeau Visiting Fellowship Prize. University of British Columbia (CAN \$225,000)

#strong[2010] APSA Luebbert Prize. best book in comparative politics (with Habyarimana, Posner, and Weinstein)

#strong[2009] #link("https://polisci.columbia.edu/")[Columbia University] Political Science Faculty Advising Award

#strong[2008] APSA Heinz Eulau prize. best article in the APSR, 2007 (with J. Habyarimana, D. Posner, and J. Weinstein)

#strong[2008] APSA Michael Wallerstein Award. best article in political economy, 2007 (with J. Habyarimana, D. Posner, and J. Weinstein)

#strong[2007] African Politics Conference Group best article in African politics. with J. Weinstein

#strong[2007] APSA Luebbert Award. best article in comparative politics 2005-06 (with J. Weinstein)

#strong[2007] Visiting fellowship. Center for International Security and Cooperation, Stanford

#strong[2006] Visiting fellowship (official fellow). Nuffield College, Oxford

#strong[2005] Sage Paper Award. best paper in comparative politics (with J. Weinstein)

#strong[2003] Harvard nominee. APSA award for best dissertation in political economy 2002-2003

#strong[2001] #link("https://academy.wcfia.harvard.edu/")[Harvard Academy for International and Area Studies] Post-Doctoral Fellowship

#strong[2000] Harvard Center for International Development Doctoral Fellowship

#strong[2000] Oxford University Medley prize. best M.Phil. thesis in economics

#strong[1999] British Council Chevening scholarship. graduate study in Oxford

#strong[1999] Distinction for best examinations performance. Economics, Oxford

#strong[1994] Trinity College Gold Medal. exceptional merit

== Grants (21)
<grants-21>
#strong[2020] Grant (#link("https://apries.uga.edu/")[UGA-APRIES];). \$150,000. Developing a meta-analytic strategy for multi-country coordinated studies measuring the prevalence of hidden populations

#strong[2020] Grant. #link("https://www.poverty-action.org/people/macartan-humphreys")[IPA];. #link("https://www.poverty-action.org/recovr-study/vulnerability-and-trust-aftermath-covid-19-uganda")[Vulnerability and Trust in the Aftermath of COVID-19 in Uganda] (\$57,000)

#strong[2019] Grant. #link("https://www.poverty-action.org/people/macartan-humphreys")[IPA];. South-North migration (with A. Scacco, B. Beber, D. Yang, and F. Foos), ca \$400,000

#strong[2016] Grant. Laura and John Arnold Foundation (with G. Blair, J. Cooper, and A. Coppock). \$491,000. #link("https://declaredesign.org/declare.pdf")[Declaring and Diagnosing Research Designs]

#strong[2014] NSF grant. research on political communication and accountability in Uganda (c\$320,000)

#strong[2013] Grants (multiple) for EGAP expansion and launch of EGAP Metaketa initiative. c\$2.9m

#strong[2013] Grant. 3IE. Information technology and democratic representation (c\$400,000)

#strong[2012] Grant. Russell Sage Foundation. Housing discrimination in New York City (\$30,000)

#strong[2012] Grant. 3IE. Continued research on post-conflict development, East Congo (\$40,000)

#strong[2011] Grant. NDI. Parliamentary communication, Uganda (\$19,000)

#strong[2010] Grant. NDI. Parliamentary communication, Uganda (\$40,000)

#strong[2010] Grant. 3IE. Post-conflict development, East Congo (\$400,000)

#strong[2009] Grant. USAID. Development of measures of local violence in East Congo (\$100,000)

#strong[2008] Grant. Folke Bernadotte Academy. Colombia reintegration process (\$57,000)

#strong[2007] Grant. CGD (with J. Weinstein). Political economy of development (\$600,000)

#strong[2006] Grant. OSI (with J. Sachs and J. Stiglitz). Resource economics (\$175,000)

#strong[2006] Grant. Folke Bernadotte Academy. Demobilization and reintegration in Aceh (\$50,000)

#strong[2003] Grant. Russell Sage Foundation. Trust and ethnicity (\$200,000)

#strong[2002] Grant. The Earth Institute. Rebel organizations in Sierra Leone (\$20,000)

#strong[2002] Grant. Harry Frank Guggenheim Foundation. Ethnic politics (\$29,608)

#strong[1997] Harvard Committee for Middle Eastern Studies summer research grant

= Writing and research
<writing-and-research>
== Books (6)
<books-6>
#strong[6];. Graeme Blair, Alexander Coppock, and Macartan Humphreys. #link("https://book.declaredesign.org/")[#emph[Research Design in the Social Sciences: Declaration, Diagnosis, and Redesign];];. Princeton University Press. 2023. #link("https://book.declaredesign.org/")[html]

#strong[5];. Macartan Humphreys and Alan M Jacobs. #link("https://macartan.github.io/integrated_inferences/")[#emph[Integrated Inferences: Causal Models for Qualitative and Mixed-Method Research];];. Cambridge University Press. 2023. #link("https://macartan.github.io/integrated_inferences/")[html]

#strong[4];. Thad Dunning, Guy Grossman, Macartan Humphreys, Susan D Hyde, Craig McIntosh, and Gareth Nellis. #emph[Information, accountability, and cumulative learning: Lessons from Metaketa I];. Cambridge University Press. 2019.

#strong[3];. Macartan Humphreys. #link("https://wwnorton.com/books/9780393263336")[#emph[Political Games];];. WW Norton & Company. 2016. #link("https://wwnorton.com/books/9780393263336")[html]

#strong[2];. James Habyarimana, Macartan Humphreys, Daniel N Posner, and Jeremy M Weinstein. #link("https://www.russellsage.org/publications/coethnicity-0")[#emph[Coethnicity: diversity and the dilemmas of collective action];];. Russell Sage Foundation. 2009. #link("https://www.russellsage.org/publications/coethnicity-0")[html]

#strong[1];. Macartan Humphreys, Jeffrey D Sachs, and Joseph E Stiglitz. #emph[Escaping the resource curse];. Columbia University Press. 2007.

== Peer-reviewed articles (45)
<peer-reviewed-articles-45>
#strong[45];. Till Tietz, Lily Medina, Georgiy Syunyaev, and Macartan Humphreys. #link("https://www.jstatsoft.org/index.php/jss/article/view/v117i01/4828")[#emph[Making, Updating, and Querying Causal Models with CausalQueries];];. Journal of Statistical Software. 1--40. 2026. #link("https://macartan.github.io/assets/pdf/papers/2026_cq.pdf")[pdf] · #link("https://www.jstatsoft.org/index.php/jss/article/view/v117i01/4828")[html] · #link("https://doi.org/10.18637/jss.v117.i01")[doi]

#strong[44];. Kristina Aleksandrovna Pedersen, Ferdinand Geissler, Felix Hartmann, Johannes Giesecke, Macartan Humphreys, and Heike Klüver. #link("https://www.pnas.org/doi/10.1073/pnas.2618942123")[#emph[Digital literacy alters engagement with emotionally manipulative political content on social media];];. Proceedings of the National Academy of Sciences. e2618942123. 2026. #link("https://macartan.github.io/assets/pdf/papers/2026_digital_literacy.pdf")[pdf] · #link("https://www.pnas.org/doi/10.1073/pnas.2618942123")[html] · #link("https://doi.org/10.1073/pnas.2618942123")[doi]

#strong[43];. Sebastian Schweighofer-Kodritsch, Steffen Huck, and Macartan Humphreys. #link("https://bibliothek.wzb.eu/pdf/2023/ii23-305r.pdf")[#emph[Political salience, endogenous bandwagoning, and regime resilience];];. Games and Economic Behavior. 2025. #link("https://macartan.github.io/assets/pdf/papers/2025_democracy.pdf")[pdf] · #link("https://bibliothek.wzb.eu/pdf/2023/ii23-305r.pdf")[html]

#strong[42];. Heiko Giebler, Johannes Giesecke, Macartan Humphreys, Swen Hutter, and Heike Klüver. #link("https://www.tandfonline.com/doi/full/10.1080/13501763.2025.2512032")[#emph[Mobilizing Europe's citizens to take action on migration and climate change: behavioral evidence from 27 EU member states];];. Journal of European Public Policy. 1--29. 2025. #link("https://macartan.github.io/assets/pdf/papers/2025_JEPP.pdf")[pdf] · #link("https://www.tandfonline.com/doi/full/10.1080/13501763.2025.2512032")[html]

#strong[41];. Macartan Humphreys. #link("https://www.degruyterbrill.com/document/doi/10.1515/jci-2024-0040/html")[#emph[Bounds on the fixed effects estimand in the presence of heterogeneous assignment propensities];];. Journal of Causal Inference. 2025. #link("https://macartan.github.io/assets/pdf/papers/2025_FE.pdf")[pdf] · #link("https://www.degruyterbrill.com/document/doi/10.1515/jci-2024-0040/html")[html]

#strong[40];. Philip Dawid, Macartan Humphreys, and Monica Musio. #link("https://journals.sagepub.com/doi/full/10.1177/00491241211036161")[#emph[Bounding causes of effects with mediators];];. Sociological Methods & Research. 00491241211036161. 2024. #link("https://macartan.github.io/assets/pdf/papers/2022_DHM_Bounding_CoE.pdf")[pdf] · #link("https://journals.sagepub.com/doi/full/10.1177/00491241211036161")[html]

#strong[39];. Felix Hartmann, Macartan Humphreys, Ferdinand Geissler, Heike Klüver, and Johannes Giesecke. #link("https://www.cambridge.org/core/journals/political-analysis/article/trading-liberties-estimating-covid19-policy-preferences-from-conjoint-data/71AB21F181572AF9C745E67B9DA796CD")[#emph[Trading Liberties: Estimating COVID-19 Policy Preferences from Conjoint Data];];. Political Analysis. 1--9. 2023. #link("https://macartan.github.io/assets/pdf/papers/2023_trading_liberties.pdf")[pdf] · #link("https://www.cambridge.org/core/journals/political-analysis/article/trading-liberties-estimating-covid19-policy-preferences-from-conjoint-data/71AB21F181572AF9C745E67B9DA796CD")[html]

#strong[38];. Ferdinand Geissler, Felix Hartmann, Macartan Humphreys, Heike Klüver, and Johannes Giesecke. #link("https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0278337")[#emph[Public support for global vaccine sharing in the COVID-19 pandemic: Evidence from Germany];];. PLOS ONE. e0278337. 2022. #link("https://macartan.github.io/assets/pdf/papers/2022_solidarity.pdf")[pdf] · #link("https://journals.plos.org/plosone/article?id=10.1371/journal.pone.0278337")[html]

#strong[37];. Macartan Humphreys. #link("https://www.sciencedirect.com/science/article/abs/pii/S0305750X22001838")[#emph[Political violence and endogenous growth];];. World Development. 105993. 2022. #link("https://macartan.github.io/assets/pdf/papers/2022_political_violence_growth_preprint.pdf")[pdf] · #link("https://www.sciencedirect.com/science/article/abs/pii/S0305750X22001838")[html]

#strong[36];. Heike Klüver, Felix Hartmann, Macartan Humphreys, Ferdinand Geissler, and Johannes Giesecke. #link("https://www.pnas.org/doi/epdf/10.1073/pnas.2109543118")[#emph[Incentives can spur COVID-19 vaccination uptake];];. Proceedings of the National Academy of Sciences. e2109543118. 2021. #link("https://macartan.github.io/assets/pdf/papers/2021_incentives.pdf")[pdf] · #link("https://www.pnas.org/doi/epdf/10.1073/pnas.2109543118")[html] · #link("https://doi.org/10.1073/pnas.2109543118")[doi]

#strong[35];. Dennis Egger, Edward Miguel, Shana S. Warren, Ashish Shenoy, Elliott Collins, Dean Karlan, Doug Parkerson, A. Mushfiq Mobarak, Günther Fink, Christopher Udry, Michael Walker, Johannes Haushofer, Magdalena Larreboure, Susan Athey, Paula Lopez-Pena, Salim Benhachmi, Macartan Humphreys, Layna Lowe, Niccoló F. Meriggi, Andrew Wabwire, C. Austin Davis, Utz Johann Pape, Tilman Graff, Maarten Voors, Carolyn Nekesa, and Corey Vernot. #link("https://www.science.org/doi/10.1126/sciadv.abe0997")[#emph[Falling living standards during the COVID-19 crisis: Quantitative evidence from nine developing countries];];. Science Advances. eabe0997. 2021. #link("https://macartan.github.io/assets/pdf/papers/2021_COVID_liv_standards.pdf")[pdf] · #link("https://www.science.org/doi/10.1126/sciadv.abe0997")[html] · #link("https://doi.org/10.1126/sciadv.abe0997")[doi]

#strong[34];. Macartan Humphreys and Alexandra Scacco. #link("https://macartan.github.io/assets/pdf/papers/2020_aggregation.pdf")[#emph[The aggregation challenge];];. World Development. 104806. 2020. #link("https://macartan.github.io/assets/pdf/papers/2020_aggregation.pdf")[pdf]

#strong[33];. Guy Grossman, Macartan Humphreys, and Gabriella Sacramone-Lutz. #link("https://www.journals.uchicago.edu/doi/pdf/10.1086/708339")[#emph[Information technology and political engagement: Mixed evidence from Uganda];];. The Journal of Politics. 1321--1336. 2020. #link("https://macartan.github.io/assets/pdf/papers/2020_tech_pol_engagement_uganda.pdf")[pdf] · #link("https://www.journals.uchicago.edu/doi/pdf/10.1086/708339")[html] · #link("https://doi.org/10.1086/708339")[doi]

#strong[32];. Thad Dunning, Guy Grossman, Macartan Humphreys, Susan D Hyde, Craig McIntosh, Gareth Nellis, Claire L Adida, Eric Arias, Clara Bicalho, Taylor C Boas, and others. #link("https://www.science.org/doi/10.1126/sciadv.aaw2612")[#emph[Voter information campaigns and political accountability: Cumulative findings from a preregistered meta-analysis of coordinated trials];];. Science Advances. eaaw2612. 2019. #link("https://macartan.github.io/assets/pdf/papers/2019_voter_account_metaanalysis.pdf")[pdf] · #link("https://www.science.org/doi/10.1126/sciadv.aaw2612")[html] · #link("https://doi.org/10.1126/sciadv.aaw2612")[doi]

#strong[31];. Macartan Humphreys, Raul Sanchez de la Sierra, and Peter Van der Windt. #link("https://www.sciencedirect.com/science/article/abs/pii/S0304387818305078")[#emph[Exporting democratic practices: Evidence from a village governance intervention in Eastern Congo];];. Journal of Development Economics. 279--301. 2019. #link("https://macartan.github.io/assets/pdf/https://www.econstor.eu/bitstream/10419/214632/1/Full-text-article-Humphreys-et-al-Exporting-democratic-practices.pdf")[pdf] · #link("https://www.sciencedirect.com/science/article/abs/pii/S0304387818305078")[html] · #link("https://doi.org/10.1016/j.jdeveco.2019.03.011")[doi]

#strong[30];. Graeme Blair, Jasper Cooper, Alexander Coppock, and Macartan Humphreys. #link("https://www.cambridge.org/core/services/aop-cambridge-core/content/view/3CB0C0BB0810AEF8FF65446B3E2E4926/S0003055419000194a.pdf/declaring_and_diagnosing_research_designs.pdf")[#emph[Declaring and diagnosing research designs];];. American Political Science Review. 838--859. 2019. #link("https://macartan.github.io/assets/pdf/papers/2019_diagnosing_design.pdf")[pdf] · #link("https://www.cambridge.org/core/services/aop-cambridge-core/content/view/3CB0C0BB0810AEF8FF65446B3E2E4926/S0003055419000194a.pdf/declaring_and_diagnosing_research_designs.pdf")[html] · #link("https://doi.org/10.1017/S0003055419000194")[doi]

#strong[29];. Peter Van der Windt, Macartan Humphreys, Lily Medina, Jeffrey F Timmons, and Maarten Voors. #link("https://journals.sagepub.com/doi/pdf/10.1177/0010414018806529")[#emph[Citizen attitudes toward traditional and state authorities: substitutes or complements?];];. Comparative Political Studies. 1810--1840. 2019. #link("https://macartan.github.io/assets/pdf/papers/2019_substitutes_complements.pdf")[pdf] · #link("https://journals.sagepub.com/doi/pdf/10.1177/0010414018806529")[html] · #link("https://doi.org/10.1177/0010414018806529")[doi]

#strong[28];. Albert H Fang, Andrew M Guess, and Macartan Humphreys. #link("https://www.journals.uchicago.edu/doi/pdf/10.1086/700107")[#emph[Can the government deter discrimination? Evidence from a randomized intervention in New York City];];. The Journal of Politics. 127--141. 2019. #link("https://macartan.github.io/assets/pdf/papers/2019_NY_discrimination.pdf")[pdf] · #link("https://www.journals.uchicago.edu/doi/pdf/10.1086/700107")[html] · #link("https://doi.org/10.1086/700107")[doi]

#strong[27];. Peter Van der Windt, Macartan Humphreys, and Raul Sanchez de la Sierra. #link("https://www.sciencedirect.com/science/article/abs/pii/S0304387818301330")[#emph[Gender quotas in development programming: Null results from a field experiment in Congo];];. Journal of Development Economics. 326--345. 2018. #link("https://www.sciencedirect.com/science/article/abs/pii/S0304387818301330")[html] · #link("https://doi.org/10.1016/j.jdeveco.2018.02.006")[doi]

#strong[26];. Macartan Humphreys. #link("https://macartan.github.io/assets/pdf/papers/2017_biases.pdf")[#emph[Commentary: Biases in the assessment of long-run effects of deworming];];. International Journal of Epidemiology. 2163--2165. 2017. #link("https://macartan.github.io/assets/pdf/papers/2017_biases.pdf")[pdf]

#strong[25];. Peter Van der Windt and Macartan Humphreys. #link("https://journals.sagepub.com/doi/abs/10.1177/0022002714553104")[#emph[Crowdseeding in Eastern Congo: Using cell phones to collect conflict events data in real time];];. Journal of Conflict Resolution. 748--781. 2016. #link("https://macartan.github.io/assets/pdf/papers/2016_crowdseeding_conflict_data.pdf")[pdf] · #link("https://journals.sagepub.com/doi/abs/10.1177/0022002714553104")[html] · #link("https://doi.org/10.1177/002200271455")[doi]

#strong[24];. Macartan Humphreys. #link("https://www.degruyter.com/document/doi/10.1515/jgd-2014-0016/html")[#emph[Reflections on the ethics of social experimentation];];. Journal of Globalization and Development. 87--112. 2015. #link("https://macartan.github.io/assets/pdf/papers/2015_reflections_ethics.pdf")[pdf] · #link("https://www.degruyter.com/document/doi/10.1515/jgd-2014-0016/html")[html] · #link("https://doi.org/10.1515/jgd-2014-0016")[doi]

#strong[23];. Brian A Nosek, George Alter, George C Banks, Denny Borsboom, Sara D Bowman, Steven J Breckler, Stuart Buck, Christopher D Chambers, Gilbert Chin, Garret Christensen, and others. #link("https://www.science.org/doi/epdf/10.1126/science.aab2374")[#emph[Promoting an open research culture];];. Science. 1422--1425. 2015. #link("https://www.science.org/doi/epdf/10.1126/science.aab2374")[html] · #link("https://doi.org/10.1126/science.aab2374")[doi]

#strong[22];. Macartan Humphreys and Alan M Jacobs. #link("https://www.cambridge.org/core/services/aop-cambridge-core/content/view/BB1DFC2FDA3D7F2224F3341042FEA5F4/S0003055415000453a.pdf/div-class-title-mixing-methods-a-bayesian-approach-div.pdf")[#emph[Mixing methods: A Bayesian approach];];. American Political Science Review. 653--673. 2015. #link("https://macartan.github.io/assets/pdf/papers/2015_mixed_methods_bayesian.pdf")[pdf] · #link("https://www.cambridge.org/core/services/aop-cambridge-core/content/view/BB1DFC2FDA3D7F2224F3341042FEA5F4/S0003055415000453a.pdf/div-class-title-mixing-methods-a-bayesian-approach-div.pdf")[html] · #link("https://doi.org/10.1017/S0003055415000453")[doi]

#strong[21];. James D Fearon, Macartan Humphreys, and Jeremy M Weinstein. #link("https://www.cambridge.org/core/services/aop-cambridge-core/content/view/142B17BE6422DA333113391802435F81/S0003055415000283a.pdf/how-does-development-assistance-affect-collective-action-capacity-results-from-a-field-experiment-in-post-conflict-liberia.pdf")[#emph[How does development assistance affect collective action capacity? Results from a field experiment in post-conflict Liberia];];. American Political Science Review. 450--469. 2015. #link("https://www.cambridge.org/core/services/aop-cambridge-core/content/view/142B17BE6422DA333113391802435F81/S0003055415000283a.pdf/how-does-development-assistance-affect-collective-action-capacity-results-from-a-field-experiment-in-post-conflict-liberia.pdf")[html] · #link("https://doi.org/10.1017/S0003055415000283")[doi]

#strong[20];. Guy Grossman, Macartan Humphreys, and Gabriella Sacramone-Lutz. #link("https://www.cambridge.org/core/journals/american-political-science-review/article/i-wld-like-u-wmp-to-extend-electricity-2-our-village-on-information-technology-and-interest-articulation/2F7F012EED269B795DF642ECFC3830AC")[#emph["I wld like u WMP to extend electricity 2 our village": On Information Technology and Interest Articulation];];. American Political Science Review. 688--705. 2014. #link("https://macartan.github.io/assets/pdf/papers/2014_ICT_constituencies.pdf")[pdf] · #link("https://www.cambridge.org/core/journals/american-political-science-review/article/i-wld-like-u-wmp-to-extend-electricity-2-our-village-on-information-technology-and-interest-articulation/2F7F012EED269B795DF642ECFC3830AC")[html] · #link("https://doi.org/10.1017/S0003055414000331")[doi]

#strong[19];. Torun Dewan, Macartan Humphreys, and Daniel Rubenson. #link("https://onlinelibrary.wiley.com/doi/abs/10.1111/ecoj.12112")[#emph[The elements of political persuasion: Content, charisma and cue];];. The Economic Journal. F257--F292. 2014. #link("https://onlinelibrary.wiley.com/doi/abs/10.1111/ecoj.12112")[html] · #link("https://doi.org/10.1111/ecoj.12112")[doi]

#strong[18];. Edward Miguel, Colin Camerer, Katherine Casey, Joshua Cohen, Kevin M Esterling, Alan Gerber, Rachel Glennerster, Don P Green, Macartan Humphreys, Guido Imbens, and others. #link("https://www.science.org/doi/10.1126/science.1245317")[#emph[Promoting transparency in social science research];];. Science. 30--31. 2014. #link("https://www.science.org/doi/10.1126/science.1245317")[html] · #link("https://doi.org/DOI:%2010.1126/science.1245317")[doi]

#strong[17];. Macartan Humphreys, Raul Sanchez de la Sierra, and Peter Van der Windt. #link("https://www.cambridge.org/core/journals/political-analysis/article/fishing-commitment-and-communication-a-proposal-for-comprehensive-nonbinding-research-registration/BD935F7843BF07F338774DAB66E74E3C")[#emph[Fishing, commitment, and communication: A proposal for comprehensive nonbinding research registration];];. Political Analysis. 1--20. 2013. #link("https://macartan.github.io/assets/pdf/papers/2013_fishing.pdf")[pdf] · #link("https://www.cambridge.org/core/journals/political-analysis/article/fishing-commitment-and-communication-a-proposal-for-comprehensive-nonbinding-research-registration/BD935F7843BF07F338774DAB66E74E3C")[html]

#strong[16];. Macartan Humphreys. #link("https://www.tandfonline.com/doi/abs/10.1080/07907184.2011.619741")[#emph[Can compactness constrain the gerrymander?];];. Irish Political Studies. 513--520. 2011. #link("https://macartan.github.io/assets/pdf/papers/2009_gerrymander.pdf")[pdf] · #link("https://www.tandfonline.com/doi/abs/10.1080/07907184.2011.619741")[html] · #link("https://doi.org/10.1080/07907184.2011.619741")[doi]

#strong[15];. Macartan Humphreys and Michael Laver. #link("https://www.cambridge.org/core/journals/british-journal-of-political-science/article/spatial-models-cognitive-metrics-and-majority-rule-equilibria/2DD51B7327329D5058DAD8E69AC9EA4F")[#emph[Spatial models, cognitive metrics, and majority rule equilibria];];. British Journal of Political Science. 11--30. 2010. #link("https://macartan.github.io/assets/pdf/papers/2010_spatial_models.pdf")[pdf] · #link("https://www.cambridge.org/core/journals/british-journal-of-political-science/article/spatial-models-cognitive-metrics-and-majority-rule-equilibria/2DD51B7327329D5058DAD8E69AC9EA4F")[html] · #link("https://doi.org/10.1017/S0007123409990263")[doi]

#strong[14];. Macartan Humphreys and Jeremy M Weinstein. #link("https://www.annualreviews.org/doi/abs/10.1146/annurev.polisci.12.060107.155922")[#emph[Field experiments and the political economy of development];];. Annual Review of Political Science. 367--378. 2009. #link("https://macartan.github.io/assets/pdf/papers/2009_field_experiments.pdf")[pdf] · #link("https://www.annualreviews.org/doi/abs/10.1146/annurev.polisci.12.060107.155922")[html]

#strong[13];. James D Fearon, Macartan Humphreys, and Jeremy M Weinstein. #link("https://www.aeaweb.org/articles?id=10.1257/aer.99.2.287")[#emph[Can development aid contribute to social cohesion after civil war? Evidence from a field experiment in post-conflict Liberia];];. American Economic Review. 287--91. 2009. #link("https://macartan.github.io/assets/pdf/papers/2009_liberia_experiment.pdf")[pdf] · #link("https://www.aeaweb.org/articles?id=10.1257/aer.99.2.287")[html] · #link("https://doi.org/10.1257/aer.99.2.287")[doi]

#strong[12];. Macartan Humphreys and Jeremy M Weinstein. #link("https://macartan.github.io/assets/pdf/papers/2009_who_fights.pdf")[#emph[Who fights? The determinants of participation in civil war];];. American Journal of Political Science. 436--455. 2008. #link("https://macartan.github.io/assets/pdf/papers/2009_who_fights.pdf")[pdf]

#strong[11];. Macartan Humphreys. #link("https://link.springer.com/article/10.1007/s00355-007-0293-5")[#emph[Existence of a multicameral core];];. Social Choice and Welfare. 503--520. 2008. #link("https://macartan.github.io/assets/pdf/papers/2008_multicameral.pdf")[pdf] · #link("https://link.springer.com/article/10.1007/s00355-007-0293-5")[html]

#strong[10];. Macartan Humphreys. #link("https://www.annualreviews.org/doi/abs/10.1146/annurev.polisci.11.062206.091849")[#emph[Coalitions];];. Annu. Rev.~Polit. Sci.. 351--386. 2008. #link("https://macartan.github.io/assets/pdf/papers/2008_coalitions.pdf")[pdf] · #link("https://www.annualreviews.org/doi/abs/10.1146/annurev.polisci.11.062206.091849")[html] · #link("https://doi.org/10.1146/annurev.polisci.11.062206.091849")[doi]

#strong[9];. James Habyarimana, Macartan Humphreys, Daniel Posner, and Jeremy Weinstein. #link("https://www.foreignaffairs.com/articles/europe/2008-06-01/ethnic-conflict-inevitable")[#emph[Better institutions, not partition];];. Foreign Affairs. 138--141. 2008. #link("https://www.foreignaffairs.com/articles/europe/2008-06-01/ethnic-conflict-inevitable")[html]

#strong[8];. James Habyarimana, Macartan Humphreys, Daniel N Posner, and Jeremy M Weinstein. #link("https://www.cambridge.org/core/journals/american-political-science-review/article/abs/why-does-ethnic-diversity-undermine-public-goods-provision/36C285D07DC0DE604BFC123F53060DF6")[#emph[Why does ethnic diversity undermine public goods provision?];];. American Political Science Review. 709--725. 2007. #link("https://macartan.github.io/assets/pdf/papers/2007_HHPW.pdf")[pdf] · #link("https://www.cambridge.org/core/journals/american-political-science-review/article/abs/why-does-ethnic-diversity-undermine-public-goods-provision/36C285D07DC0DE604BFC123F53060DF6")[html]

#strong[7];. Macartan Humphreys. #link("https://www.jstor.org/stable/27698135#metadata_info_tab_contents")[#emph[Strategic ratification];];. Public Choice. 191--208. 2007. #link("https://macartan.github.io/assets/pdf/papers/2007_ratification.pdf")[pdf] · #link("https://www.jstor.org/stable/27698135#metadata_info_tab_contents")[html]

#strong[6];. Macartan Humphreys and Jeremy M Weinstein. #link("https://macartan.github.io/assets/pdf/papers/2007_demobilization.pdf")[#emph[Demobilization and reintegration];];. Journal of Conflict Resolution. 531--567. 2007. #link("https://macartan.github.io/assets/pdf/papers/2007_demobilization.pdf")[pdf]

#strong[5];. Macartan Humphreys, William A Masters, and Martin E Sandbu. #link("https://www.cambridge.org/core/journals/world-politics/article/role-of-leaders-in-democratic-deliberations-results-from-a-field-experiment-in-sao-tome-and-principe/72AD6B9F5EC7A83BA08425F918F981A9")[#emph[The role of leaders in democratic deliberations: results from a field experiment in São Tomé and Príncipe];];. World Politics. 583--622. 2006. #link("https://macartan.github.io/assets/pdf/papers/2007_leaders_deliberations.pdf")[pdf] · #link("https://www.cambridge.org/core/journals/world-politics/article/role-of-leaders-in-democratic-deliberations-results-from-a-field-experiment-in-sao-tome-and-principe/72AD6B9F5EC7A83BA08425F918F981A9")[html]

#strong[4];. Macartan Humphreys and Jeremy M Weinstein. #link("https://www.cambridge.org/core/journals/american-political-science-review/article/handling-and-manhandling-civilians-in-civil-war/4981647EDFE411635EB2086C4A851BFA")[#emph[Handling and manhandling civilians in civil war];];. American Political Science Review. 429--447. 2006. #link("https://macartan.github.io/assets/pdf/papers/2006_civil_war.pdf")[pdf] · #link("https://www.cambridge.org/core/journals/american-political-science-review/article/handling-and-manhandling-civilians-in-civil-war/4981647EDFE411635EB2086C4A851BFA")[html]

#strong[3];. Macartan Humphreys and Robert Bates. #link("https://www.cambridge.org/core/journals/british-journal-of-political-science/article/political-institutions-and-economic-policies-lessons-from-africa/FE95258ED6F07C0B9C15249B2154B048")[#emph[Political institutions and economic policies: Lessons from Africa];];. British Journal of Political Science. 403--428. 2005. #link("https://macartan.github.io/assets/pdf/papers/2005_lessons_africa.pdf")[pdf] · #link("https://www.cambridge.org/core/journals/british-journal-of-political-science/article/political-institutions-and-economic-policies-lessons-from-africa/FE95258ED6F07C0B9C15249B2154B048")[html]

#strong[2];. Macartan Humphreys. #link("https://journals.sagepub.com/doi/10.1177/0022002705277545")[#emph[Natural resources, conflict, and conflict resolution: Uncovering the mechanisms];];. Journal of Conflict Resolution. 508--537. 2005. #link("https://macartan.github.io/assets/pdf/papers/2005_JCR_Natural_Resources.pdf")[pdf] · #link("https://journals.sagepub.com/doi/10.1177/0022002705277545")[html]

#strong[1];. Macartan Humphreys. #link("https://www.cairn.info/revue-tiers-monde-2003-2-page-269.htm")[#emph[Aspects économiques des guerres civiles];];. Revue Tiers Monde. 269--295. 2003. #link("https://www.cairn.info/revue-tiers-monde-2003-2-page-269.htm")[html]

== Book chapters (8)
<book-chapters-8>
#strong[8];. Anna Wilke and Macartan Humphreys. #link("https://www.semanticscholar.org/paper/Field-Experiments%2C-Theory%2C-and-External-Validity-Wilke-Humphreys/54d4efc6b2c9020da0a275273ccb7c8703181dea")[#emph[Field experiments, theory, and external validity];];. In The SAGE Handbook of Research Methods in Political Science and International Relations. edited by Luigi Curini and Robert Franzese. SAGE. pp.~1007--35. 2020. #link("https://macartan.github.io/assets/pdf/papers/2019_field_experiment.pdf")[pdf] · #link("https://www.semanticscholar.org/paper/Field-Experiments%2C-Theory%2C-and-External-Validity-Wilke-Humphreys/54d4efc6b2c9020da0a275273ccb7c8703181dea")[html]

#strong[7];. James D Fearon and Macartan Humphreys. #link("https://library.oapen.org/bitstream/handle/20.500.12657/25125/9780198829591_Towards_Gender_Equity_in_Development.pdf?sequence=1#page=242")[#emph[Why do women co-operate more in women's groups?];];. In Towards Gender Equity in Development. edited by Siwan Anderson, Lori Beaman, and Jean-Philippe Platteau. Oxford University Press. pp.~217--244. 2018. #link("https://macartan.github.io/assets/pdf/papers/2018_women_development.pdf")[pdf] · #link("https://library.oapen.org/bitstream/handle/20.500.12657/25125/9780198829591_Towards_Gender_Equity_in_Development.pdf?sequence=1#page=242")[html]

#strong[6];. Macartan Humphreys. #link("https://www.tandfonline.com/doi/abs/10.1080/07907184.2011.619741")[#emph[Can compactness constrain the gerrymander?];];. In Hard Questions for Democracy. edited by Raj Chari. Routledge. Reprint of Humphreys (2011). 2012. #link("https://macartan.github.io/assets/pdf/papers/2009_gerrymander.pdf")[pdf] · #link("https://www.tandfonline.com/doi/abs/10.1080/07907184.2011.619741")[html] · #link("https://doi.org/10.1080/07907184.2011.619741")[doi]

#strong[5];. Macartan Humphreys. #link("https://www.hpcrresearch.org/sites/default/files/publications/Essay.pdf")[#emph[Economics and Violent Conflict];];. In Peace Conflict and Development in Africa: A Reader. edited by Erin McCandless and Tony Karbo. University for Peace. Excerpts. 2011. #link("https://macartan.github.io/assets/pdf/papers/2003_essay_economics_violent_conflict.pdf")[pdf] · #link("https://www.hpcrresearch.org/sites/default/files/publications/Essay.pdf")[html]

#strong[4];. Macartan Humphreys and Jeremy M Weinstein. #link("https://doi.org/10.4324/9780203886915-11")[#emph[Demobilization and reintegration in Sierra Leone: Assessing progress];];. In Security and Post-Conflict Reconstruction: Dealing with Fighters in the Aftermath of War. edited by Robert Muggah. Routledge. pp.~47--86. 2009. #link("https://doi.org/10.4324/9780203886915-11")[html]

#strong[3];. James Habyarimana, Macartan Humphreys, Daniel N Posner, and Jeremy M Weinstein. #link("https://muse.jhu.edu/book/10853")[#emph[Coethnicity and Trust];];. In Whom Can We Trust?: How Groups, Networks, and Institutions Make Trust Possible. edited by Karen S Cook, Margaret Levi, and Russell Hardin. Russell Sage Foundation. pp.~42--64. 2009. #link("https://macartan.github.io/assets/pdf/papers/2009_coethnicity_trust.pdf")[pdf] · #link("https://muse.jhu.edu/book/10853")[html]

#strong[2];. Macartan Humphreys and Habaye Ag Mohamed. #link("https://openknowledge.worldbank.org/bitstream/handle/10986/7437/344110v10PAPER101Official0Use0only1.pdf?sequence=1&isAllowed=y")[#emph[Senegal and Mali: A Comparative Study of Rebellions in West Africa];];. In Understanding Civil War: Evidence and Analysis. edited by Paul Collier and Nicholas Sambanis. World Bank. pp.~247--302. 2005. #link("https://macartan.github.io/assets/pdf/papers/2005_senegal_mali.pdf")[pdf] · #link("https://openknowledge.worldbank.org/bitstream/handle/10986/7437/344110v10PAPER101Official0Use0only1.pdf?sequence=1&isAllowed=y")[html]

#strong[1];. Macartan Humphreys. #link("https://doi.org/10.1515/9781685857561-004")[#emph[Natural Resources and Armed Conflicts: Issues and Options];];. In Profiting from Peace: Managing the Resource Dimensions of Civil War. edited by Karen Ballentine and Heiko Nitzschke. Lynne Rienner Publishers. pp.~25--52. 2005. #link("https://doi.org/10.1515/9781685857561-004")[html]

== Grey literature and reviews (10)
<grey-literature-and-reviews-10>
#strong[10];. Macartan Humphreys. #link("https://www.comparativepoliticsnewsletter.org/wp-content/uploads/2026/03/APSA-CP-Newsletter-Spring-2026.pdf")[#emph[Resting Papers];];. APSA Comparative Politics Newsletter. Spring 2026. Published within In Memoriam: Kimuli Kasara.. 2026. #link("https://macartan.github.io/assets/pdf/papers/2026_resting_papers.pdf")[pdf] · #link("https://www.comparativepoliticsnewsletter.org/wp-content/uploads/2026/03/APSA-CP-Newsletter-Spring-2026.pdf")[html]

#strong[9];. Nora Chirikure and Macartan Humphreys. #link("https://wzb.eu/en/node/82498")[#emph[Wenn Nord und Süd zusammenarbeiten: Erfahrungen aus einem Projekt in Uganda];];. WZB-Mitteilungen. 2024. #link("https://macartan.github.io/assets/pdf/papers/2024_wzb_mitteilungen_chirikure.pdf")[pdf] · #link("https://wzb.eu/en/node/82498")[html]

#strong[8];. Macartan Humphreys. #link("https://hdl.handle.net/10419/327729")[#emph[Das globale Impfversagen: Die Frage des Patentschutzes muss neu diskutiert werden];];. WZB-Mitteilungen. 2022. #link("https://macartan.github.io/assets/pdf/papers/2022_wzb_mitteilungen_vaccine.pdf")[pdf] · #link("https://hdl.handle.net/10419/327729")[html]

#strong[7];. Constantin Manuel Bosancianu, Ana Garcia-Hernandez, and Macartan Humphreys. #link("https://wzb-ipi.github.io/assets/pdf/mitteilungen/2020-Bosancianu-humphreys-garcia.pdf")[#emph[Trotz Risiken und Nebenwirkungen: Die Chancen der Bürgerbeteiligung in der Entwicklungspolitik];];. WZB-Mitteilungen. 2020. #link("https://macartan.github.io/assets/pdf/papers/2020_wzb_mitteilungen_bosancianu.pdf")[pdf] · #link("https://wzb-ipi.github.io/assets/pdf/mitteilungen/2020-Bosancianu-humphreys-garcia.pdf")[html]

#strong[6];. Publications Planning Ad Hoc Committee. #link("https://doi.org/10.1017/S1049096513001923")[#emph[Report to APSA Council: Publications Planning Ad Hoc Committee];];. PS: Political Science & Politics. 2014. #link("https://macartan.github.io/assets/pdf/papers/2014_APSA_publications_planning.pdf")[pdf] · #link("https://doi.org/10.1017/S1049096513001923")[html] · #link("https://doi.org/10.1017/S1049096513001923")[doi]

#strong[5];. Macartan Humphreys. #link("https://macartan.github.io/assets/pdf/papers/2013_Trudeau.pdf")[#emph[Experimental Research, Development Policy, and Agency Politics in the Congo: Reflections on a Null Result];];. Trudeau Foundation Papers. 2014. #link("https://macartan.github.io/assets/pdf/papers/2013_Trudeau.pdf")[pdf]

#strong[4];. Macartan Humphreys. #link("https://www.jstor.org/stable/41623699?seq=1#metadata_info_tab_contents")[#emph[Ethnicity and the Politics of AIDS: A Discussion of Boundaries of Contagion: How Ethnic Politics Have Shaped Government Responses to AIDS];];. Perspectives on Politics. 2011. #link("https://macartan.github.io/assets/pdf/papers/2011_politics_aids.pdf")[pdf] · #link("https://www.jstor.org/stable/41623699?seq=1#metadata_info_tab_contents")[html]

#strong[3];. Macartan Humphreys. #link("https://goodauthority.org/news/ethical-challenges-of-embedded-experimentation/")[#emph[Ethical Challenges of Embedded Experimentation];];. Comparative Democratization. 2011. #link("https://macartan.github.io/assets/pdf/papers/2011_embedded_experimentation.pdf")[pdf] · #link("https://goodauthority.org/news/ethical-challenges-of-embedded-experimentation/")[html]

#strong[2];. James D Fearon, Macartan Humphreys, and Jeremy M Weinstein. #link("https://doi.org/10.1596/1020-797x_11_2_50")[#emph[Evaluating Community-Driven Reconstruction: Lessons from post-conflict Liberia];];. Development Outreach. 2009. #link("https://doi.org/10.1596/1020-797x_11_2_50")[html] · #link("https://doi.org/10.1596/1020-797x_11_2_50")[doi]

#strong[1];. Macartan Humphreys. #link("https://doi.org/10.1002/j.1538-165X.2004.tb01311.x")[#emph[States and Markets: A Primer in Political Economy];];. Political Science Quarterly. Review of Adam Przeworski, States and Markets: A Primer in Political Economy (Cambridge University Press, 2003). 2004. #link("https://macartan.github.io/assets/pdf/papers/2004_review_przeworski_states_markets.pdf")[pdf] · #link("https://doi.org/10.1002/j.1538-165X.2004.tb01311.x")[html] · #link("https://doi.org/10.1002/j.1538-165X.2004.tb01311.x")[doi]

= Software
<software>
== Current (5)
<current-5>
#strong[2025] #link("https://cran.r-project.org/package=CausalQueries")[#emph[CausalQueries];];. R package to make, update, and query causal models With A. Jacobs, L. Medina, and others.

#strong[2018] #link("https://cran.r-project.org/package=DeclareDesign")[#emph[DeclareDesign];];. R package for diagnosing and improving research designs With G. Blair, J. Cooper, A. Coppock, N. Fultz.

#strong[2018] #link("https://cran.r-project.org/package=DesignLibrary")[#emph[DesignLibrary];];. R package for quickly simulating canonical research designs With G. Blair, J. Cooper, A. Coppock, C. Correia, L. Medina, N. Fultz.

#strong[2018] #link("https://cran.r-project.org/package=Fabricatr")[#emph[Fabricatr];];. R package for simulating social science data before it is collected With G. Blair, J. Cooper, A. Coppock, A. Rudkin, N. Fultz.

#strong[2026] #link("https://cran.r-project.org/package=randomizr")[#emph[randomizr];];. R package for random assignment and sampling in experiments

== Previous (1)
<previous-1>
#strong[2018--2026] #link("https://cran.r-project.org/package=estimatr")[#emph[estimatr];];. Fast estimators for design-based inference (authorship ended 2026) With G. Blair, J. Cooper, A. Coppock, L. Sonnet, N. Fultz.

= Professional activities
<professional-activities>
== Journals (12)
<journals-12>
#link("https://www.apsanet.org/apsr")[Associate Editor, American Political Science Review] (2024--)

Guest editor, Proceedings of the National Academy of Sciences (PNAS) (2026)

Editorial board: Irish Political Studies (2008--)

Editorial board: Journal of Conflict Resolution (2015--)

Editorial board: Political Science Research and Methods (2013--)

Editorial board: American Journal of Political Science (2009--2013)

Editorial board: Games (2012--2019)

Editorial board: Journal of Experimental Political Science (2015--2017)

Editorial board: #link("https://www.apsanet.org/apsr")[American Political Science Review] (2016--2024)

== Reviewer (3)
<reviewer-3>
Political science: APSR, AJPS, BJPS, IO, JCR, JPR, JOP, Perspectives on Politics, Political Analysis, PSRM, QRPS, World Politics

Economics: AER, AEJ, Journal of African Economies, JDE, Journal of Public Economic Theory, QJE, REStat, World Bank Economic Review

Other: Science, Science Advances, BMJ, PNAS, Norton, Cambridge University Press, Princeton University Press

== Professional associations (11)
<professional-associations-11>
#link("https://epssnet.org/")[Founding member and secretary, European Political Science Society (EPSS)] (2025--)

#link("https://egap.org/")[Founding member, Evidence on Governance and Politics (EGAP)] (2008--)

#link("https://entwicklungsoekonomischer-ausschuss.de/ueber/subpage1/?lang=en")[Member, German Economics Association Research Group on Development Economics] (2018--)

Member, American Political Science Association (2002--)

Member, American Economics Association (various years)

#link("https://www.poverty-action.org/people/macartan-humphreys")[Affiliated researcher, IPA] (c. 2016--)

President, Experimental Section, American Political Science Association (2016--2018)

#link("https://capersconference.wordpress.com/conference/previous-capers/")[Founding member, Contemporary African Political Economy Research Seminar (CAPERS)]

#link("http://www.hicn.org/")[Senior affiliate, Households in Conflict Network (HiCN)]

Board member, Working Group on African Political Economy (WGAPE) (2013--2015)

Member, Laboratory in Comparative Ethnic Processes (LiCEP)

== Committees (15)
<committees-15>
APSA CP Sage best paper prize (2023)

APSA Heinz Eulau prize committee (2015)

APSA QMMR Sartori Prize Committee chair (2015)

APSA Experiments Section dissertation prize committee chair (2013)

APSA Publications Planning Committee (2013)

APCG dissertation prize committee chair (2011)

APSA Comparative Politics Section and Experimental Section best book committees (2010--11)

APSA conference section chair, Comparative Politics of Developing Areas (2010)

African Studies Association subtheme chair, New Directions: Politics and Policy (2010)

Member of Executive Committee and Budget Committee, Columbia Institute for African Studies (2003--2006)

Member, APSR Research Ethics panel

Member, EPSA Diversity Committee

#link("https://www.apsanet.org/TASK-FORCES")[APSA Committee on Human Subjects Research]

Member, Scientific Council of the Institute for Empirical Research in Political Economy

Panelist, National Science Foundation

== Advisory boards (4)
<advisory-boards-4>
#link("https://www.wfp.org/publications/annual-report-strategic-advisory-panel-impact-evaluation-wfp")[Member, Strategic Advisory Panel on Impact Evaluation, World Food Programme] (2021--)

#link("https://cedilprogramme.org/cedil-research-priorities/")[Advisor, Center of Excellence for Development Impact and Learning (CEDIL)]

#link("https://egap.org/")[Director, Evidence in Governance and Politics Network (EGAP)] (2012--2015)

Member of the UN Millennium Development Goals poverty task force (2002--2005)

== Teaching
<teaching>
Materials and syllabi: #link("https://macartan.github.io/teaching/")[macartan.github.io/teaching];.

#strong[Causal inference.] #link("https://macartan.github.io/ci/")[Causal Inference and Experimental Design] (Humboldt); #link("https://integrated-inferences.github.io/short-course/")[Causal models for qualitative inference and mixed methods] (GESIS, 2026)

#strong[Experimental design.] EGAP Learning Days: Ghana (2015); Malawi (2017); Njala College, Sierra Leone (2014); #link("https://egap.github.io/learningdays-resources/abidjan_2026/index.html")[Abidjan (2026)]. Other short courses: Center for Development Strategies, New York (2011); NYU-AD (2015, 2016); Essex Summer School (2016); University of Cologne (2017).

#strong[Development and related.] political economy of development (#link("https://macartan.github.io/assets/pdf/PED_2004_syllabus.doc")[2004], #link("https://macartan.github.io/assets/pdf/teaching/PED_2010_syllabus.pdf")[2009], #link("https://macartan.github.io/assets/pdf/teaching/PED_2010_syllabus.pdf")[2010], #link("https://macartan.github.io/assets/pdf/teaching/PED_2018_syllabus.pdf")[2018]); discrimination and political inequality (#link("https://macartan.github.io/assets/pdf/teaching/POLINQ_2018_syllabus.pdf")[2018]); comparative politics field seminar (#link("https://macartan.github.io/assets/pdf/teaching/CP_2013_syllabus.pdf")[2013], #link("https://macartan.github.io/assets/pdf/teaching/CP_2014_Handbook.pdf")[2014 handbook], #link("https://macartan.github.io/assets/pdf/teaching/CP_2014_Handbook.pdf")[2015 handbook]); development strategies / SSDS (#link("https://macartan.github.io/teaching/ssds-2016")[2015--16], #link("https://macartan.github.io/teaching/ssds-2023")[2023]; Humboldt #link("https://macartan.github.io/teaching/ds-hu-2023")[2023]); political violence (#link("https://macartan.github.io/assets/pdf/teaching/VIOLENCE_2010_syllabus.pdf")[2010], #link("https://macartan.github.io/assets/pdf/teaching/VIOLENCE_2011_syllabus.pdf")[2011]); ethnic politics (#link("https://macartan.github.io/assets/pdf/teaching/ETH_2008_syllabus.pdf")[2008]); African civil wars (#link("https://macartan.github.io/assets/pdf/teaching/CW_2005_syllabus.pdf")[2005]); African politics (#link("https://macartan.github.io/assets/pdf/teaching/AF_syllabus_2004.pdf")[2004])

#strong[Game theory.] #link("https://macartan.github.io/gt/")[Game Theory] (Humboldt, 2027); formal theory and political philosophy (#link("https://macartan.github.io/assets/pdf/teaching/Phil_2014_Syllabus.pdf")[2014]); game theory and political theory (#link("https://macartan.github.io/assets/pdf/teaching/GTPT_2008_syllabus.pdf")[2008], #link("https://macartan.github.io/assets/pdf/teaching/GTPT_2009_syllabus.pdf")[2009], #link("https://macartan.github.io/assets/pdf/teaching/GTPT_2010_syllabus.pdf")[2010], #link("https://macartan.github.io/assets/pdf/teaching/GTPT_2011_syllabus.pdf")[2011]); doing game theory (#link("https://macartan.github.io/assets/pdf/teaching/GT_2003_syllabus.pdf")[2003], #link("https://macartan.github.io/assets/pdf/teaching/GT_2004_syllabus.pdf")[2004], #link("https://macartan.github.io/assets/pdf/teaching/GT_2005_syllabus.pdf")[2005])

#strong[Research seminars.] senior honors thesis seminar (#link("https://macartan.github.io/assets/pdf/teaching/HON_2014_syllabus.pdf")[2014--15], #link("https://macartan.github.io/assets/pdf/teaching/HON_2014_syllabus.pdf")[2015--16], #link("https://macartan.github.io/assets/pdf/teaching/HON_2016_syllabus.pdf")[2016--17], #link("https://macartan.github.io/teaching/honors-seminar-21-22")[2021--22]); dissertation seminar (#link("https://macartan.github.io/assets/pdf/teaching/DISS_2007_syllabus.pdf")[2007]); #link("https://macartan.github.io/dd_bootcamp/")[DeclareDesign bootcamp] (EUI, 2024); #link("https://macartan.github.io/writing_seminar/")[writing seminar] (Humboldt / Trinity)

== PhDs advised (28)
<phds-advised-28>
PhDs advised: #link("https://politicalscience.yale.edu/people/kate-baldwin")[Kate Baldwin] (Yale); #link("https://www.giga-hamburg.de/de/das-giga/team/dr-bernd-beber")[Bernd Beber] (NYU; RWI); #link("https://www.abhitbhandari.com/")[Abhit Bhandari] (Temple); #link("https://www.jasper-cooper.com/")[Jasper Cooper] (UCSD); #link("https://essentialimpact.org/about#team")[Grant Gordon] (IRC); #link("https://web.sas.upenn.edu/ggros/")[Guy Grossman] (U Penn); #link("https://www.sowi.hu-berlin.de/de/lehrbereiche/vergleichende-politikwissenschaft/personen/anselm-hager")[Anselm Hager] (Humboldt); #link("https://www.womblebonddickinson.com/us/people/patrice-howard")[Patrice Howard] (Social Impact); #link("https://www.idinsight.org/person/salif-jaiteh/")[Salif Jaiteh] (IDinsight); #link("https://politicalscience.yale.edu/people/sarah-khan")[Sarah Khan] (Yale; American); #link("https://polisci.msu.edu/people/directory/conroy-krutz-jeff.html")[Jeff Krutz] (MSU); #link("https://www.ifpri.org/profile/jordan-kyle")[Jordan Kyle] (IFPRI); #link("https://www.uai.cl/profesores/gobierno/carmen-le-foulon")[Carmen le Foulon] (PCU, Chile); #link("https://www.thomasleavitt.com/")[Thomas Leavitt] (Harvard); #link("https://www.summerlindsey.com/")[Summer Lindsey] (Rutgers); #link("https://scholars.duke.edu/person/eric.mvukiyehe")[Eric Mvukiyehe] (World Bank; Duke); #link("https://abiola1864.github.io/")[Abiola Oyebanjo] (Policy Innovation Center); #link("https://www.laurapaler.com/")[Laura Paler] (Pitt; American); #link("https://as.nyu.edu/faculty/cyrus-samii.html")[Cyrus Samii] (NYU); #link("https://www.wzb.eu/en/persons/alexandra-scacco")[Alexandra Scacco] (NYU; WZB); #link("https://kunaalsharma.com/")[Kunaal Sharma] (ETH); #link("https://cprindia.org/people/neelanjan-sircar/")[Neelanjan Sircar] (Centre for Policy Research); #link("https://liberalarts.du.edu/about/people/liz-sheridan-sperber")[Elizabeth Sperber] (U Denver); #link("https://as.vanderbilt.edu/political-science/bio/georgiy-syunyaev/")[Georgiy Syunyaev] (Vanderbilt); Camille Strauss-Kahn; #link("https://as.nyu.edu/faculty/anna-wilke.html")[Anna Wilke] (Wash U; NYU); #link("https://publish.illinois.edu/mwinters")[Matthew Winters] (UIUC); #link("https://nyuad.nyu.edu/en/academics/divisions/social-science/faculty/peter-van-der-windt.html")[Peter van der Windt] (NYU-AD).

== Public presentations (168)
<public-presentations-168>
Presentations at conferences and seminars including The Africa Economics Research Consortium (Nairobi) (2001); APSA (2001, 2002, 2004, 2005, 2006, 2007, 2008, 2010, 2013, 2015, 2017, 2021, 2022); Arizona State University (2015); Bamberg (2017); Berghof Foundation (Beirut) (2026); Bocconi (#link("https://macartan.github.io/slides/202306_Bocconi.html")[2023], #link("https://macartan.github.io/slides/2025_sorting.html")[2025]); BYU (2014); Brown University (2009); Brookings (2016); Collège de France (2007); CUNY (2005); Concern (2009); DEval (2019); DFID (Nairobi, Kinshasa, and London) (2012, 2013, 2014, 2017, 2018, 2019); ECPR (Marburg) (2003); EGAP Learning Days (2014, 2015, 2017, 2026); EPSS (#link("https://macartan.github.io/slides/replication_2026.html")[2026]); ESMT (#link("https://macartan.github.io/slides/lebanon_2026.html")[2026]); EUI (2022, #link("https://macartan.github.io/slides/20231130_sl_cahw.html")[2023], #link("https://macartan.github.io/slides/humanshields_2026.html")[2026]); FU Berlin (#link("https://macartan.github.io/slides/2024_crises.html")[2024]); Georgetown University (2007); Goodenough College (2013); Göttingen (2017); Gothenburg (2017); Harvard (African Studies) (2003); Harvard (PPE Seminar) (2002, 2015); Harvard (Political Violence Group) (2006); Harvard Academy (2009, 2014); Hebrew University (2013); Heidelberg University (2013, 2017); Hertie School of Governance, Berlin (2013, 2022, #link("https://macartan.github.io/slides/trauma_2026.html")[2026]); IDRC (Ottawa) (2001); The International Peace Academy (2004, 2005, 2006); The International Peace Institute (2009); The International Peace Research Institute (Oslo) (2001, 2004); International Rescue Committee, NY and DRC (2008, 2010, 2011, 2012); University of Cologne (2017); LMU Munich (2022); LSE (2010, 2012, 2025); Makerere University (2006); Nova Business School, Lisbon (2013); NYU-AD (2015, 2016); Oxford (CSAE) (2000, 2006, #link("https://podcasts.ox.ac.uk/csae-conference-2017-keynote-reflections-evidence-age-fake-news-and-discredited-expertise")[2017] (keynote)); Oxford (Nuffield) (2000, 2005, 2006, 2009, 2013, 2018); MIT (2002, 2016); NYU (2004, 2006, 2008, 2009, 2010, 2012, 2024); Panthéon-Sorbonne University (2022); Polmeth Europe (TCD) (#link("https://macartan.github.io/slides/polmeth_europe_2026.html")[2026] (keynote)); Princeton (2005, 2007, 2010, 2014, 2015); Princeton IAS (2015); Rice University (2015, 2024); Rochester (2009); Rutgers (2011); SEEDEC (keynote) (2017); RWI (#link("https://macartan.github.io/slides/202410_RWI.html")[2024], 2025); Stanford (2003, 2007, 2009, 2012); SUNY (2010); TU Berlin (2013); Trinity College Dublin (2007, 2009, 2022, #link("https://macartan.github.io/slides/tcd_2023.html")[2023], 2024, #link("https://macartan.github.io/slides/2025_TIME_keynote.html")[2025] (keynote)); Universidad Javeriana (Bogotá) (2003); University of Basel (#link("https://macartan.github.io/slides/CAHW.html")[2026]); University of Benin (2020); University of British Columbia (2003, 2011, 2012); UC Berkeley (2012); UC Irvine (2002); UCLA (2002); UC San Diego (2013); UCL (2010, 2013, 2018); University of Konstanz (2015); University of Michigan (2015); University of Maryland (2011); University of Essex (2018); University of Toronto (#link("https://www.youtube.com/watch?v=EXu9eWlLYtE")[2013]); University of Washington (2012); University of Wisconsin (2016); Wageningen University (2009, 2013); Washington University (2004); WIDER (2022); World Bank (1999, 2009, 2010, 2013, 2014, 2015, 2017); World Food Programme (2020, #link("https://macartan.github.io/slides/2020312_humphreys_wfp.html")[2023]); WZB (2012, 2013, 2014, 2015, 2016); Yale (2003, 2005, 2006, 2008, 2009, 2021).

= Other
<other>
== Languages
<languages>
Reasonable French, advancing German, declining Irish and Wolof.

== Field research
<field-research>
Chad, Colombia, DR Congo, Gambia, Ghana, Guinea Bissau, Haiti, India, Indonesia, Lebanon, Liberia, Mali, Mauritania, Morocco, Nigeria, Sao Tome e Principe, Senegal, Sierra Leone, Uganda.
