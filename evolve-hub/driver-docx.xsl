<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" 
  xmlns:xs="http://www.w3.org/2001/XMLSchema" 
  xmlns:hub="http://transpect.io/hub" 
  xmlns:css="http://www.w3.org/1996/css"
  xmlns:dbk="http://docbook.org/ns/docbook" 
  xmlns:xlink="http://www.w3.org/1999/xlink"
  xmlns:functx="http://www.functx.com"
  xmlns:ts="http://www.transcript-verlag.de/transpect"
  xmlns:tr="http://transpect.io"
  xmlns="http://docbook.org/ns/docbook" 
  xpath-default-namespace="http://docbook.org/ns/docbook"
  exclude-result-prefixes="xs hub dbk ts tr xlink functx" 
  version="2.0">
  

  <xsl:import href="http://transpect.io/xslt-util/isbn/xsl/isbncheck.xsl"/>
  <xsl:import href="http://transpect.io/xslt-util/isbn/xsl/isbnformat.xsl"/>
  <xsl:import href="http://this.transpect.io/a9s/common/evolve-hub/driver-docx.xsl"/>  
  <xsl:import href="http://this.transpect.io/a9s/ts/xsl/shared-variables.xsl"/>

  <xsl:param name="s9y2" as="xs:string?"/>

  <xsl:template match="/" mode="custom-2">
    <xsl:variable name="out-dir" as="element(keyword)"
                  select="hub/info/keywordset[@role eq 'hub']/keyword[@role eq 'archive-dir-uri']"/>
    <xsl:variable name="basename" as="element(keyword)" 
                  select="hub/info/keywordset[@role eq 'hub']/keyword[@role eq 'source-basename']"/>
    <xsl:copy>
      <xsl:apply-templates mode="#current"/>
    </xsl:copy>
    <xsl:if test="//bibliomixed[not(ancestor::bibliography[@role = ('Citavi', 'Citavi-formatted', 'CSL', 'CSL-formatted')])][node()]">
      <xsl:result-document href="{concat($out-dir, '/', $basename, '.bib.txt')}" 
                           method="text" media-type="text/plain" encoding="UTF-8">
        <xsl:value-of select="string-join(//bibliomixed, '&#xa;')"/>
      </xsl:result-document>
    </xsl:if>
  </xsl:template>

  <xsl:template match="para[matches(@role, $hub:figure-copyright-statement-role-regex)]
                           [not(..[self::caption])]" mode="hub:figure-captions">
    <caption>
      <xsl:copy>
        <xsl:apply-templates select="node()" mode="#current"/>
      </xsl:copy>
    </caption>
  </xsl:template>

  <xsl:template match="figure[following-sibling::*[1][self::caption]]" mode="custom-1">
    <xsl:copy>
      <xsl:apply-templates select="@*, node()" mode="#current"/>
      <caption>
          <xsl:apply-templates select="following-sibling::*[1][self::caption]/node()" mode="#current"/>  
      </caption>
    </xsl:copy>
  </xsl:template>
  
  <xsl:template match="caption[preceding-sibling::*[1][self::figure]] | *[self::para[@role = 'tsdedication'] or self::css:rule/@name = 'tsdedication' ]/@css:text-align" mode="custom-1"/>

  <xsl:template match="*[self::table | self::informaltable]/@css:padding-left | *[self::table | self::informaltable]/@css:padding-right | *[self::table | self::informaltable]/@css:width" mode="hub:clean-hub"/>
  
  <xsl:template match="/hub/info/css:rules" mode="custom-1">
    <xsl:copy>
      <xsl:apply-templates select="@*, node()" mode="#current"/>
    </xsl:copy>
    <xsl:variable name="temp-isbn" as="xs:string?" select="replace($basename, '^.+\d(\d{4}).*$', '97838394$10')"/>
    <xsl:variable name="meta-doi" as="xs:string?" select="if (/hub/info/keywordset/keyword[@role = 'DOI'][normalize-space()]) 
      then replace(string-join(/hub/info/keywordset/keyword[@role = 'DOI']), '^.*doi\.org/', '', 's') 
      else ()"/>
    <!--  <xsl:message select="'temp-isbn: ', $temp-isbn, ' calc isbn: ', tr:check-isbn($temp-isbn, 13), 'ges: ', concat('10.14361/', replace($basename, '^.+\d(\d{4}).*$', '97838394$1'), tr:check-isbn($temp-isbn, 13))"/>-->
    <!-- https://redmine.le-tex.de/issues/12499 add doi for chunking later (for calculate chunk DOIs) -->
    <xsl:if test="not(biblioid[@class='doi'])">
      <biblioid class="doi">
        <xsl:choose>
          <xsl:when test="$meta-doi[matches(., '\S')]">
            <xsl:value-of select="$meta-doi"/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat('10.14361/', replace($basename, '^.+\d(\d{4}).*$', '97838394$1'), tr:check-isbn($temp-isbn, 13))"/>
          </xsl:otherwise>
        </xsl:choose>
      </biblioid>
    </xsl:if>
    <xsl:if test="not(biblioid[@class='isbn'])">
      <biblioid class="isbn">
        <xsl:choose>
          <xsl:when test="/hub/info/keywordset/keyword[@role = 'PDF-ISBN'][matches(., '\S')]">
            <xsl:value-of select="normalize-space(replace(string-join(/hub/info/keywordset/keyword[@role = 'PDF-ISBN'], ''), '^.*PDF-ISBN:?\p{Zs}*', '', 's'))"/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="tr:format-isbn(concat(replace($basename, '^.+\d(\d{4}).*$', '97838394$1'), tr:check-isbn($temp-isbn, 13)))"/>
          </xsl:otherwise>
        </xsl:choose>
      </biblioid>
    </xsl:if>
  </xsl:template>

  <xsl:template match="bibliography[preceding-sibling::*[1][self::bridgehead]]" mode="custom-2" priority="3">
    <xsl:copy>
      <xsl:apply-templates select="@*" mode="#current"/>
      <info>
        <title>
          <xsl:copy-of select="preceding-sibling::*[1][self::bridgehead]/@*,
                               preceding-sibling::*[1][self::bridgehead]/node()"/>
        </title>
        <xsl:if test="..[self::hub]"><xsl:call-template name="create-chunk-DOI"/></xsl:if>
      </info>
      <xsl:apply-templates mode="#current"/>
    </xsl:copy>
  </xsl:template>


<!--  <xsl:template match="bibliography/info" mode="custom-2">
    <xsl:copy>
      <xsl:apply-templates select="node()" mode="#current"/>i
      <xsl:if test="../..[self::hub]">
        <xsl:call-template name="create-chunk-DOI">
          <xsl:with-param name="context" as="element(*)" select="." tunnel="yes"/>
        </xsl:call-template>
      </xsl:if>
    </xsl:copy>
  </xsl:template>-->

  <xsl:template match="  chapter/info[not(biblioset[@role='chunk-metadata'])] 
                       | part/info[not(biblioset[@role='chunk-metadata'])] 
                       | /*/*[self::appendix|self::bibliography]/info[not(biblioset[@role='chunk-metadata'])]" mode="custom-2">
    <xsl:copy>
      <xsl:apply-templates select="@*, node()" mode="#current"/>
      <xsl:call-template name="create-chunk-DOI">
        <xsl:with-param name="context" as="element(*)" select="." tunnel="yes"/>
      </xsl:call-template>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="biblioset[@role='chunk-metadata'][empty(biblioid[@role='tsmetachunkdoi'])]" mode="custom-2">
    <xsl:copy>
      <xsl:apply-templates select="@*, node()" mode="#current"/>
      <xsl:call-template name="create-chunk-DOI">
        <xsl:with-param name="context" as="element(*)" select="." tunnel="yes"/>
      </xsl:call-template>
    </xsl:copy>
  </xsl:template>
  
  <xsl:template match="keywordset[@role='titlepage']/keyword[@role = ('Print-ISBN', 'Print-ISBN', 'ePUB-ISBN')]/text()" mode="custom-1">
    <xsl:value-of select="translate(., '-', '‑')"/>
  </xsl:template>

  <xsl:variable name="book-part-chapters" select="/*/part/*[exists(info) or self::bibliography] |
                                                  /*/*[self::chapter|self::bibliography|self::appendix|self::colophon|self::preface|
                                                       self::glossary|self::article|self::acknowledgements]"/>

  <xsl:template name="create-chunk-DOI">
    <xsl:param name="context" as="element(*)?" tunnel="yes"/>
    <xsl:variable name="ancestor" select="ancestor-or-self::*[self::bibliography | self::part| self::chapter | self::appendix | self::colophon | 
                                                              self::preface | self::glossary|self::article|self::acknowledgements][1]"/>
    <xsl:variable name="counter" select="if ($ancestor[self::part]) 
                                          then concat('NO-DOI-', $ancestor/info/title)
                                          else xs:string(format-number(index-of($book-part-chapters, $ancestor), '000'))" as="xs:string?"/>
    <xsl:choose>
      <xsl:when test="empty($context) or $context[self::info]">
        <!-- create whole biblioset if it doesn’t exist-->
        <biblioset role="chunk-metadata">
          <biblioid role="tsmetachunkdoi" otherclass="chunk-doi" srcpath="{generate-id()}">
           <xsl:value-of select="if ($ancestor[self::part]) 
                                        then concat(/*/info/biblioid[@class= 'isbn'], '/', $counter) 
                                        else concat(/*/info/biblioid[@class= 'doi'], '-', $counter)"/>
          </biblioid>
        </biblioset>
      </xsl:when>
      <xsl:otherwise>
        <!-- if biblioset exists but not chunk DOI, it is inserted-->
        <biblioid role="tsmetachunkdoi" otherclass="chunk-doi" srcpath="{generate-id()}">
          <xsl:value-of select="concat(/*/info/biblioid[@class= 'doi'], '-', $counter)"/>
        </biblioid>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>


  <xsl:template match="part" mode="hub:ids">
    <xsl:copy>
      <xsl:apply-templates select="." mode="hub:ids-atts"/>
      <xsl:apply-templates select="@* except @xml:id | node()" mode="#current"/>
    </xsl:copy>
   <!-- add id to part to allow DOIs  -->
  </xsl:template>
  
  <xsl:template match="part" mode="hub:ids-atts">
    <xsl:attribute name="xml:id" 
      select="concat(
                'Part', 
                string(
                  count( 
                    ( //part ) [. &lt;&lt; current()]
                  ) 
                  + 1 
                )
              )"/>
  </xsl:template>

  <xsl:template match="/hub/@xml:lang" mode="hub:split-at-tab">
    <!-- replace language with lang from metadata, https://redmine.le-tex.de/issues/18318 -->
    <xsl:attribute name="{name()}" select="if (/hub/info/keywordset[@role = 'titlepage']/keyword[@role='Sprache'][normalize-space()]) 
                                           then /hub/info/keywordset[@role = 'titlepage']/keyword[@role='Sprache'] 
                                           else ."/>
  </xsl:template>
  
  <xsl:template match="/hub[@xml:lang = 'en']/info/keywordset[@role = 'titlepage']/keyword//text()" mode="custom-2">
    <!-- replace quotation marks in title pages in english titles, https://redmine.le-tex.de/issues/13838 -->
    <xsl:sequence select="translate(., '»«›‹',  '“”ʻʼ')"/>
  </xsl:template>

  <xsl:template match="text()[matches(., '[&#8544;-&#8575;]')]" mode="custom-1">
    <!-- replace roman numerals with numbers, https://redmine.le-tex.de/issues/17148#change -->
    <xsl:value-of select="tr:roman-numeral-to-letter(.)"/>
  </xsl:template>
  
  <xsl:template match="text()[matches(., '[&#xfe0f;&#x200F;]')]" mode="hub:dissolve-sidebars-without-purpose" priority="15">
    <!-- replace emojiji selectors and rtl char, https://redmine.le-tex.de/issues/19956, https://redmine.le-tex.de/issues/21041 -->
    <xsl:value-of select="translate(., '[&#xfe0f;&#x200F;]', '')"/>
  </xsl:template>
  
  <xsl:template match="footnote/para/phrase[@role = 'hub:identifier']/phrase" mode="custom-2">
    <xsl:apply-templates select="node()" mode="#current"/>
  </xsl:template>

  <xsl:template match="para[matches(@role, '^ts(two|one)column$')]" mode="hub:split-at-tab">
    <xsl:processing-instruction name="{$pi-xml-name}" select="concat(replace(@role, '^ts', '\\'), ' ')"/>
  </xsl:template>

  <xsl:template match="phrase[matches(@role, '^tslang')]" mode="hub:dissolve-sidebars-without-purpose">
    <xsl:copy>
      <xsl:attribute name="xml:lang" select="replace(@role, '^tslang', '')"/>
        <xsl:apply-templates select="@* except @role, node()" mode="#current"/>
    </xsl:copy>
  </xsl:template>
  
<!--  <xsl:template match="phrase[matches(@role, '^tslang')]" mode="hub:dissolve-sidebars-without-purpose">
    <xsl:variable name="context" select="."/>"
    <xsl:variable name="lang" select="replace(@role, '^tslang', '')"/>
    <xsl:variable name="splitted" as="item()*">
      <xsl:analyze-string select="text()" regex="([‐/-])">
        <xsl:matching-substring>
          <xsl:sequence select="."/>
        </xsl:matching-substring>
        <xsl:non-matching-substring>
          <xsl:element name="phrase">
            <xsl:attribute name="xml:lang" select="$lang"/>
            <xsl:sequence select="."/>
          </xsl:element>
        </xsl:non-matching-substring>
      </xsl:analyze-string>
    </xsl:variable>
    <xsl:sequence select="reverse($splitted)"/>
  </xsl:template>-->
  
  <xsl:template match="para[not(@role)][not(matches(., '\S'))][@css:page-break-before]" mode="hub:split-at-tab">
    <xsl:text>&#xa;</xsl:text>
    <xsl:processing-instruction name="{$pi-xml-name}" select="'\newpage '"/>
  </xsl:template>

  <xsl:template match="phrase[not(normalize-space())][not(*)]" mode="hub:preprocess-hierarchy">
    <!--  https://redmine.le-tex.de/issues/20917-->
    <xsl:choose>
      <xsl:when test="@xml:lang or @role or @*[starts-with(name(),'css:text-decoration')]">
        <xsl:copy>
          <xsl:apply-templates select="(@xml:lang | @role | @srcpath | @*[starts-with(name(),'css:text-decoration')]), node()" mode="#current"/>
        </xsl:copy>
      </xsl:when>
    <xsl:otherwise>
      <xsl:apply-templates select="node()" mode="#current"/>
    </xsl:otherwise>
    </xsl:choose>
  </xsl:template>


  <xsl:template name="alt-texts">
   <!-- https://redmine.le-tex.de/issues/18173-->
    <xsl:variable name="alt" as="element(para)*">
      <xsl:variable name="srcpath" select="@srcpath"/>
      <xsl:for-each-group select="..[self::para]/../* | 
                                  ..[self::phrase]/..[self::para]/../*" 
                         group-starting-with="para[*[self::mediaobject|self::inlinemediaobject|self::phrase[mediaobject|inlinemediaobject]]]">
        <xsl:if test="current-group()[self::para[*[self::mediaobject|self::inlinemediaobject][@srcpath = $srcpath]]] or 
                      current-group()[self::para[phrase/*[self::mediaobject|self::inlinemediaobject][@srcpath = $srcpath]]]  ">
          <xsl:sequence select="current-group()[self::para[matches(@role, 'tsfigurealt')]][1]"/>
        </xsl:if>
      </xsl:for-each-group>
    </xsl:variable>
    <xsl:choose> 
      <xsl:when test="$alt[normalize-space()]">
        <alt><xsl:apply-templates select="$alt" mode="text-only"/></alt>
      </xsl:when>
      <xsl:otherwise>   
        <xsl:apply-templates select="alt" mode="hub:split-at-tab"/>
      </xsl:otherwise>
    </xsl:choose>
    <!-- https://redmine.le-tex.de/issues/18173 -->
  </xsl:template>

  <xsl:template match="annotation" mode="hub:dissolve-sidebars-without-purpose">
    <!-- https://redmine.le-tex.de/issues/13166 -->
  </xsl:template>
  
  <xsl:template match="para[matches(@role, $info-doi)]" mode="hub:process-meta-sidebar">
    <biblioid otherclass="{if(@role eq 'tsmetadoi') then 'book-doi' else 'chunk-doi'}">
      <xsl:apply-templates select="@*" mode="#current"/>
      <xsl:value-of select="normalize-space(.)"/>
    </biblioid>
  </xsl:template>

  <xsl:template match="*[sidebar[@role = 'chunk-metadata']]" mode="hub:process-meta-sidebar" priority="5">
    <xsl:copy>
      <xsl:apply-templates select="@*, (title | titleabbrev | subtitle | author | para[@role[matches(.,'^(tsauthor|tssubheading)')]])" mode="#current"/>
      <xsl:apply-templates select="sidebar[@role = 'chunk-metadata']" mode="#current"/>
      <xsl:apply-templates select="node() except (title | titleabbrev | subtitle | author | para[@role[matches(.,'^(tsauthor|tssubheading)')]] | sidebar[@role = 'chunk-metadata'])" mode="#current"/>
    </xsl:copy>
  </xsl:template>

 <!-- pull meta infos after headings -->
  <xsl:template match="para[matches(@role, '^(tsheading|toctitle)')][preceding-sibling::*[1][@role = 'chunk-metadata']]" mode="hub:reorder-marginal-notes">
    <xsl:next-match/>
    <xsl:apply-templates select="preceding-sibling::*[1][@role = 'chunk-metadata']" mode="#current">
      <xsl:with-param name="process-meta-section" tunnel="yes" as="xs:boolean" select="true()"/>
    </xsl:apply-templates>
  </xsl:template>

  <xsl:template match="sidebar[@role = 'chunk-metadata']" mode="hub:reorder-marginal-notes">
    <xsl:param name="process-meta-section" tunnel="yes" as="xs:boolean?"/>
    <xsl:if test="$process-meta-section or preceding-sibling::*[1][@role = ('tsheadlineleft', 'tsheadlineright', 'tsheadlineauthor', 'tsheading1', 'tsheading2', 'tsauthor', 'tsauthornotoc')]">
      <xsl:next-match/>
    </xsl:if>
  </xsl:template>

  <xsl:template match="para[matches(@role, '^tsauthor(notoc)?$')]" mode="hub:process-meta-sidebar">
    <author>
      <personname>
        <othername>  
          <xsl:apply-templates select="@*, node()" mode="#current"/>
        </othername>
      </personname>
    </author>
  </xsl:template>

  <xsl:template match="para[matches(@role, 'tsheadlineauthor')][$s9y2 = 'mono']" mode="hub:dissolve-sidebars-without-purpose">
    <!-- https://redmine.le-tex.de/issues/15030 -->
  </xsl:template>

  <xsl:template match="hub[$s9y2 = 'mono']/info/keywordset[@role = 'titlepage']/*[last()]" mode="hub:dissolve-sidebars-without-purpose">
    <xsl:next-match/>
    <xsl:if test="/hub/para[matches(@role, 'tsheadlineauthor')]">
      <keyword role="Run_Autor"><xsl:apply-templates select="/hub/para[matches(@role, 'tsheadlineauthor')][1]/node()" mode="#current"/></keyword>
    </xsl:if>
  </xsl:template>

  <xsl:template match="para[matches(@role, $hub:blockquote-role-regex)]
                           [not(processing-instruction())]
                           [not(matches(., '\S'))]
                           [preceding-sibling::*[1][matches(@role, $hub:blockquote-role-regex)]]
                           [following-sibling::*[1][matches(@role, $hub:blockquote-role-regex)]]" mode="hub:ids" priority="3">
    <!-- https://redmine.le-tex.de/issues/15240 -->
    <xsl:copy>
      <xsl:apply-templates select="@*" mode="#current"/>
      <xsl:variable name="vertical-space" select="if (matches(@role, $poem-role-regex)) then '0' else '1'"/>
      <!-- https://redmine.le-tex.de/issues/18845#note-10 -->
      <xsl:processing-instruction name="latex" select="concat('\tpNewPar[',$vertical-space,'\baselineskip]')"/>
    </xsl:copy>  
  </xsl:template>

  <xsl:template match="phrase[matches(@role, '^tsemph')]/@*[starts-with(name(), 'css:')] | 
                       css:rule[matches(@name, '^tsemph')]/@*[starts-with(name(), 'css:')]" mode="hub:postprocess-lists" priority="13">
    <!-- https://redmine.le-tex.de/issues/15620 -->
  </xsl:template>
  
  <!-- https://redmine.le-tex.de/issues/16004 -->
  
  <xsl:function name="hub:is-inline-block-equation" as="xs:boolean">
    <xsl:param name="para" as="element(para)"/>
    <xsl:sequence select="exists($para[(count(*) eq 1 or (count(*) eq 2 and phrase[matches(.,'^[\.,:;!?]$')])) 
                            and inlineequation 
                            and matches(normalize-space(string-join((text()|phrase/text()))),'^[\.,:;!?]$' )])"/>
                            
  </xsl:function>
  
  <xsl:template match="para[hub:is-inline-block-equation(.)]/inlineequation" mode="custom-1">
    <xsl:copy>
      <xsl:attribute name="role" select="string-join((@role, 'render-inline-as-display-equation'), ' ')"/>
      <xsl:apply-templates select="@* except @role, node()" mode="#current"/>
    </xsl:copy>
  </xsl:template>
  
  <xsl:template match="para[hub:is-inline-block-equation(.)]/*:inlineequation[../following-sibling::*[1]
                                                                                                     [self::*:para]
                                                                                                     [empty(*:inlineequation)]
                                                                                                     [*:phrase[matches(@role, $formula_alt_role_regex)]]]/*[1]" mode="hub:split-at-tab" priority="5">
    <!-- https://redmine.le-tex.de/issues/20167 -->
    <alt>
      <xsl:apply-templates select="../../following-sibling::*[1]/phrase[matches(@role, $formula_alt_role_regex)]" mode="text-only"/>
    </alt>
    <xsl:next-match/>
  </xsl:template>
  
  <xsl:template match="phrase[matches(@role, $formula_alt_role_regex)]
                             [..[self::para][empty(inlineequation)]
                                [preceding-sibling::*[1][self::para[hub:is-inline-block-equation(.)]]]
                             ]" mode="hub:split-at-tab"/>
  
  <xsl:template match="div[@role= 'tsboxquotation']" mode="hub:clean-hub">
    <!--  https://redmine.le-tex.de/issues/16263-->
    <blockquote>
      <xsl:attribute name="role" select="'tsquotation'"/>
      <xsl:apply-templates select="@* except @role, node()" mode="#current"/>
    </blockquote>
  </xsl:template>  
  
 <xsl:template match="table/textobject[not(*)]" mode="custom-1">
    <!-- https://redmine.le-tex.de/issues/16840-->
 </xsl:template>
      
  <xsl:template match="/hub/info/keywordset[@role = 'titlepage']/keyword[@role = 'Widmung']" mode="hub:split-at-tab">
    <!-- https://redmine.le-tex.de/issues/16444-->
  </xsl:template>

  <xsl:template match="footnote//phrase[@role = 'hub:separator'][matches(., '^\p{Zs}+$')]" mode="hub:split-at-tab"/>
  
  <!--  https://redmine.le-tex.de/issues/17245
        remove row bg color since word saves colors at the cell rather than the row -->
  
  <xsl:template match="row/@css:background-color" mode="custom-1"/>
  
  <xsl:template match="title/phrase[@role = 'hub:caption-text']/tab" mode="custom-1"/>
  
  <xsl:template match="title/phrase[@role = 'hub:caption-text']/text()[1][preceding-sibling::*[1][self::tab]]" mode="custom-1">
   <!-- https://redmine.le-tex.de/issues/17690 strip whitespace for structuring--> 
    <xsl:value-of select="replace(., '^\p{Zs}+', '')"/>
  </xsl:template>
  
 <!--  <xsl:template match="|hub/section[matches(@role,$part-heading-role-regex)]/section[matches(@role, concat('^[a-z]{1,3}(heading(enumerated)?1(review)?|journalreviewheading|',
                                                                                                            replace($list-of-figures-regex, '^\^(.+)\$$', '$1'),
                                                                                                            '|', replace($list-of-tables-regex, '^\^(.+)\$$', '$1'),
                                                                                                            ')(', $suffixes-regex, ')?$'))]" mode="hub:postprocess-hierarchy">
    <chapter>
      <xsl:apply-templates select="@*, node()" mode="#current"/>
    </chapter>
  </xsl:template> -->
  
  <xsl:template match="section[matches(@role, concat('(', $list-of-figures-regex,'|', $list-of-tables-regex, ')(', $suffixes-regex, ')?$'))]" 
                mode="hub:postprocess-hierarchy" priority="5">
    <chapter><!--https://redmine.le-tex.de/issues/18164-->
      <xsl:apply-templates select="@*, node()" mode="#current"/>
    </chapter>
  </xsl:template>
  
  <xsl:template match="chapter/title[@role = 'tsheading1review']" mode="hub:process-meta-sidebar">
    <xsl:apply-templates select="..//para[@role = 'tsreviewer']" mode="#current">
      <xsl:with-param name="reviewer-as-author" as="xs:boolean" select="true()" tunnel="yes"/>
    </xsl:apply-templates>
    <xsl:next-match/>
  </xsl:template>

  <xsl:template match="para[@role = 'tsreviewer']" mode="hub:process-meta-sidebar">
    <xsl:param name="reviewer-as-author" as="xs:boolean?" tunnel="yes"/>
    <xsl:choose>
      <xsl:when test="$reviewer-as-author">
        <author role="override">
          <personname>
            <othername>  
              <xsl:apply-templates select="@*, node()" mode="#current"/>
            </othername>
          </personname>
        </author></xsl:when>
      <xsl:otherwise>
        <xsl:next-match/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  
  <xsl:function name="hub:is-itemized-list-because-we-know-better" as="xs:boolean">
    <xsl:param name="list" as="element(*)"/>
    <xsl:sequence select="(every $item in $list/listitem/para satisfies ($item[not(tab) and not(phrase[@role='hub:identifier'])]
                                                                                                     [@css:list-style-type[not(. = 'ordinal')]]))
                         and (every $li in $list/listitem satisfies ($li[para[normalize-space()]]))"/>
  </xsl:function>
    
  <xsl:template match="orderedlist" priority="3" mode="hub:postprocess-lists">
<xsl:message select="'11111', every $item in ./listitem/para satisfies ($item[not(tab) and not(phrase[@role='hub:identifier'])]
                                                                                                     [@css:list-style-type[not(. = 'ordinal')]])"/>
    <xsl:message select="'22222', every $li in ./listitem satisfies ($li[para[normalize-space()]])"/>
    <xsl:choose> 
      <xsl:when test="hub:is-itemized-list-because-we-know-better(.)">
        <itemizedlist mark="">
          <xsl:apply-templates select="@*, node()" mode="#current"/>
        </itemizedlist>
      </xsl:when>
      <xsl:otherwise><xsl:next-match/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  
</xsl:stylesheet>
