# Run with `DRAWEXE -i -f script.tcl`

pload MODELING
pload VISUALIZATION

set outFile "ring_base_pad.brep"

### VARIABLES ###

set connectorBaseHeight 45.00
set connectorBaseLength 41.00
set connectorBaseWidth 33.00
set ringHeightExtra 4.15
set ringRadius 76.55
set ringToConnectorArcRadius 9.50
set ringWidth 12.0
set topFilletRadius 2.00

# Sketch Z Offset
set sketchZ 6.50
set padLength [expr {13.00 + $ringHeightExtra}]

### DERIVED ###

set halfBase [expr {$connectorBaseWidth / 2.0}]
set innerRingRadius [expr {$ringRadius - $ringWidth}]

# X coordinate of the center of both left and right connector arcs
set rightCx [expr {$connectorBaseWidth / 2.0 + $ringToConnectorArcRadius}]
set leftCx [expr {-$rightCx}]

# Y Coordinate of the base:
# ||(0, 0) - (rightCx, baseY)|| = ringRadius + ringToConnectorArcRadius
# sqrt((0 - rightCx)^2 + (0 - baseY)^2) = (...)^2
# rightCx^2 + baseY^2 = ...
# baseY = sqrt((...)^2 - rightCx^2)
set baseY [expr {\
    -sqrt(pow($ringRadius + $ringToConnectorArcRadius, 2) - pow($rightCx, 2))\
}]

set pRightCCenter [list $rightCx $baseY $sketchZ]
set pLeftCCenter [list $leftCx $baseY $sketchZ]

# Tangency points between the large ring circle and the small connector arcs:
# (rightCx, baseY) is the vector to pRightCCenter, the tangent point lies
# at a fraction of that vector.
set ringCenterToTangentRatio \
    [expr {$ringRadius / ($ringRadius + $ringToConnectorArcRadius)}]
set rightTangentX [expr {$rightCx * $ringCenterToTangentRatio}]
set tangentY [expr {$baseY * $ringCenterToTangentRatio}]
set leftTangentX [expr {-$rightTangentX}]

### MODELING ###

# RingBaseSketch

vertex v1 [expr {$connectorBaseWidth / -2.0}] $baseY $sketchZ
vertex v2 [expr {$connectorBaseWidth / 2.0}] $baseY $sketchZ
edge eBottom v1 v2
vertex vRightTangent $rightTangentX $tangentY $sketchZ
vertex vLeftTangent $leftTangentX $tangentY $sketchZ

set zAxis [list 0 0 1]
set xAxis [list 1 0 0]

circle cRight {*}$pRightCCenter {*}$zAxis {*}$xAxis $ringToConnectorArcRadius
mkedge eRight cRight vRightTangent v2
# direction: v2 -> vRightTangent
reverse eRight

circle cOuter 0 0 $sketchZ {*}$zAxis {*}$xAxis $ringRadius
mkedge eOuter cOuter vRightTangent vLeftTangent

circle cLeft {*}$pLeftCCenter {*}$zAxis {*}$xAxis $ringToConnectorArcRadius
mkedge eLeft cLeft v1 vLeftTangent
# direction: vLeftTangent -> v1
reverse eLeft

wire wOuter -unsorted eBottom eRight eOuter eLeft

circle cInner 0 0 $sketchZ {*}$zAxis {*}$xAxis $innerRingRadius
mkedge eInner cInner
wire wInner eInner
orientation wInner REVERSED

mkplane fSketch wOuter 1
add wInner fSketch

# RingBasePad

copy fSketch fPadStart
ttranslate fPadStart 0 0 [expr {$padLength / -2.0}]
prism ringBasePad fPadStart 0 0 $padLength

# TopFillet

explode ringBasePad E
blend topFillet ringBasePad \
    $topFilletRadius ringBasePad_7 \
    $topFilletRadius ringBasePad_10 \
    $topFilletRadius ringBasePad_12

# ConnectionMasterSketch

set lowerScrewDiameter 15.0
set upperScrewDiameter 15.5
set lowerScrewOffset 2.3
set upperScrewOffset 3.5

copy ringBasePad_3 eConnBottom
ttranslate eConnBottom 0 [expr {-$connectorBaseLength}] 0
copy eConnBottom e1
explode e1 V
copy e1_1 v1
copy e1_2 v2

mkpoint pLowerScrewC v1
translate pLowerScrewC \
    [expr {$connectorBaseWidth / 2.0}] \
    0 \
    [expr {$lowerScrewOffset + $lowerScrewDiameter / 2.0}]

set yAxisNeg [list 0 -1 0]
circle cLowerScrew {*}[pnt pLowerScrewC] \
    {*}$yAxisNeg {*}$xAxis [expr $lowerScrewDiameter / 2.0]
mkedge eLowerScrew cLowerScrew
wire wLowerScrew eLowerScrew

# $lowerScrewOffset + $lowerScrewDiameter + 2 * __middleSegHalfLen__ + 
#   $upperScrewDiameter / 2 - $upperScrewOffset + $connectorBaseWidth / 2
#   = $connectorBaseHeight
set middleSegHalfLen [expr {
    ($connectorBaseHeight
    - $lowerScrewOffset
    - $lowerScrewDiameter
    - $upperScrewDiameter / 2.0
    + $upperScrewOffset
    - $connectorBaseWidth / 2.0) / 2.0
}]

copy pLowerScrewC pUpperScrewC
translate pUpperScrewC 0 0 [expr {
    $lowerScrewDiameter / 2.0 + 2 * $middleSegHalfLen + $upperScrewDiameter / 2.0
}]
circle cUpperScrew {*}[pnt pUpperScrewC] \
    {*}$yAxisNeg {*}$xAxis [expr $upperScrewDiameter / 2.0]
mkedge eUpperScrew cUpperScrew
wire wUpperScrew eUpperScrew

copy v1 v3
ttranslate v3 0 0 [expr {$lowerScrewOffset + $lowerScrewDiameter + $middleSegHalfLen}]
edge e2 v1 v3

copy v2 v4
ttranslate v4 0 0 [expr {$lowerScrewOffset + $lowerScrewDiameter + $middleSegHalfLen}]
edge e3 v2 v4

edge e4 v3 v4

copy v3 v5
ttranslate v5 0 0 \
    [expr {$middleSegHalfLen + $upperScrewDiameter / 2.0 - $upperScrewOffset}]
edge e5 v3 v5

copy v4 v6
ttranslate v6 0 0 \
    [expr {$middleSegHalfLen + $upperScrewDiameter / 2.0 - $upperScrewOffset}]
edge e6 v4 v6

copy pUpperScrewC pArcC
translate pArcC 0 0 -$upperScrewOffset
circle cArc {*}[pnt pArcC] \
    {*}$yAxisNeg {*}$xAxis [expr $connectorBaseWidth / 2.0]
mkedge eArc cArc v6 v5

wire wConnectionMaster e2 e4 e3 e1 e6 eArc e5

# SideCurvesSketch

explode wConnectionMaster V
explode topFillet V

set pSideStart [pnt wConnectionMaster_5]
set pSideEnd [pnt topFillet_6]

set sideX [lindex $pSideStart 0]
set sideStartY [lindex $pSideStart 1]
set sideStartZ [lindex $pSideStart 2]
set sideEndY [lindex $pSideEnd 1]
set sideEndZ [lindex $pSideEnd 2]

set sidePole1YOffset 16.9316
set sidePole2YOffset 23.5583

beziercurve cSideCurve 4 \
    $sideX $sideStartY $sideStartZ \
    $sideX [expr {$sideStartY + $sidePole1YOffset}] $sideStartZ \
    $sideX [expr {$sideStartY + $sidePole2YOffset}] $sideEndZ \
    $sideX $sideEndY $sideEndZ
mkedge eSideCurve cSideCurve

# TopCurveSketch

copy pArcC pTopCurveStart
translate pTopCurveStart 0 0 $halfBase

explode ringBasePad_4 V
mkpoint pTopCurveEnd ringBasePad_4_1
translate pTopCurveEnd [expr {$connectorBaseWidth / 2.0}] 0 0

set pTopStart [pnt pTopCurveStart]
set topStartX [lindex $pTopStart 0]
set topStartY [lindex $pTopStart 1]
set topStartZ [lindex $pTopStart 2]

set pTopEnd [pnt pTopCurveEnd]
set topCurveEndX [lindex $pTopEnd 0]
set topCurveEndY [lindex $pTopEnd 1]
set topCurveEndZ [lindex $pTopEnd 2]

set topPole1YOffset 14.93392613090525
set topPole2YOffset 24.25851301799609
set topPole2ZOffsetFromEnd 16.517326797807512
set topPole3YOffsetFromEnd -6.60249557861333

bsplinecurve cTopCurve 3 3 \
    0 4 \
    1 1 \
    2 4 \
    $topStartX $topStartY $topStartZ 1.0 \
    $topStartX [expr {$topStartY + $topPole1YOffset}] $topStartZ 1.0 \
    $topStartX [expr {$topStartY + $topPole2YOffset}] \
        [expr {$topCurveEndZ + $topPole2ZOffsetFromEnd}] 1.0 \
    $topStartX [expr {$topCurveEndY + $topPole3YOffsetFromEnd}] \
        $topCurveEndZ 1.0 \
    $topCurveEndX $topCurveEndY $topCurveEndZ 1.0
mkedge eTopCurve cTopCurve

# Gordon <-- TODO: 8.0.1

explode topFillet E

wire wBackCurve -unsorted topFillet_2 topFillet_4 topFillet_6
concatC0wire eBackCurve wBackCurve

copy eSideCurve eSideCurveLeft
ttranslate eSideCurveLeft [expr {-$connectorBaseWidth}] 0 0

set gordonProfileFront eArc
set gordonProfileBack eBackCurve
set gordonGuideLeft eSideCurveLeft
set gordonGuideMiddle eTopCurve
set gordonGuideRight eSideCurve

proc lerp {a b t} {
    expr {$a * (1.0 - $t) + $b * $t}
}

proc bezier4 {p0 p1 p2 p3 t} {
    set u [expr {1.0 - $t}]
    expr {\
        $u * $u * $u * $p0 \
        + 3.0 * $u * $u * $t * $p1 \
        + 3.0 * $u * $t * $t * $p2 \
        + $t * $t * $t * $p3\
    }
}

proc curvePointSide {x t} {
    global sideStartY sideStartZ sideEndY sideEndZ
    global sidePole1YOffset sidePole2YOffset

    set y [bezier4 \
        $sideStartY \
        [expr {$sideStartY + $sidePole1YOffset}] \
        [expr {$sideStartY + $sidePole2YOffset}] \
        $sideEndY \
        $t]
    set z [bezier4 $sideStartZ $sideStartZ $sideEndZ $sideEndZ $t]

    list $x $y $z
}

proc curvePointFront {u} {
    global connectorBaseWidth sideStartY sideStartZ

    set halfWidth [expr {$connectorBaseWidth / 2.0}]
    set x [lerp [expr {-$halfWidth}] $halfWidth $u]
    set z [expr {$sideStartZ + sqrt($halfWidth * $halfWidth - $x * $x)}]

    list $x $sideStartY $z
}

proc curvePointBack {u} {
    global connectorBaseWidth sideEndY sideEndZ topFilletRadius

    set halfWidth [expr {$connectorBaseWidth / 2.0}]
    set x [lerp [expr {-$halfWidth}] $halfWidth $u]
    set arcStart [expr {-$halfWidth + $topFilletRadius}]
    set arcEnd [expr {$halfWidth - $topFilletRadius}]
    set topZ [expr {$sideEndZ + $topFilletRadius}]

    if {$x < $arcStart} {
        set dx [expr {$x - $arcStart}]
        set z [expr {$sideEndZ + sqrt($topFilletRadius * $topFilletRadius - $dx * $dx)}]
    } elseif {$x > $arcEnd} {
        set dx [expr {$x - $arcEnd}]
        set z [expr {$sideEndZ + sqrt($topFilletRadius * $topFilletRadius - $dx * $dx)}]
    } else {
        set z $topZ
    }

    list $x $sideEndY $z
}

proc curvePointTop {t} {
    global topStartX topStartY topStartZ
    global topCurveEndY topCurveEndZ
    global topPole1YOffset topPole2YOffset
    global topPole2ZOffsetFromEnd topPole3YOffsetFromEnd

    set p0 [list $topStartX $topStartY $topStartZ]
    set p1 [list $topStartX [expr {$topStartY + $topPole1YOffset}] $topStartZ]
    set p2 [list \
        $topStartX \
        [expr {$topStartY + $topPole2YOffset}] \
        [expr {$topCurveEndZ + $topPole2ZOffsetFromEnd}]\
    ]
    set p3 [list \
        $topStartX \
        [expr {$topCurveEndY + $topPole3YOffsetFromEnd}] \
        $topCurveEndZ\
    ]
    set p4 [list $topStartX $topCurveEndY $topCurveEndZ]

    set poles [list $p0 $p1 $p2 $p3 $p4]
    set knots [list 0.0 0.0 0.0 0.0 1.0 2.0 2.0 2.0 2.0]
    set degree 3
    set u [expr {$t * 2.0}]

    if {$u >= 2.0} {
        return $p4
    }

    set span $degree
    for {set i $degree} {$i < 5} {incr i} {
        if {$u >= [lindex $knots $i] && $u < [lindex $knots [expr {$i + 1}]]} {
            set span $i
            break
        }
    }

    set d {}
    for {set j 0} {$j <= $degree} {incr j} {
        lappend d [lindex $poles [expr {$span - $degree + $j}]]
    }

    for {set r 1} {$r <= $degree} {incr r} {
        for {set j $degree} {$j >= $r} {incr j -1} {
            set i [expr {$span - $degree + $j}]
            set denom [expr {[lindex $knots [expr {$i + $degree - $r + 1}]] - [lindex $knots $i]}]
            if {$denom == 0.0} {
                set alpha 0.0
            } else {
                set alpha [expr {($u - [lindex $knots $i]) / $denom}]
            }

            set prev [lindex $d [expr {$j - 1}]]
            set curr [lindex $d $j]
            set next {}
            for {set k 0} {$k < 3} {incr k} {
                lappend next [lerp [lindex $prev $k] [lindex $curr $k] $alpha]
            }
            lset d $j $next
        }
    }

    lindex $d $degree
}

proc coonsPoint {u v} {
    global connectorBaseWidth

    set left [curvePointSide [expr {-$connectorBaseWidth / 2.0}] $v]
    set right [curvePointSide [expr {$connectorBaseWidth / 2.0}] $v]
    set front [curvePointFront $u]
    set back [curvePointBack $u]

    set c00 [curvePointFront 0.0]
    set c10 [curvePointFront 1.0]
    set c01 [curvePointBack 0.0]
    set c11 [curvePointBack 1.0]

    set out {}
    for {set i 0} {$i < 3} {incr i} {
        set ruledProfiles [lerp [lindex $front $i] [lindex $back $i] $v]
        set ruledGuides [lerp [lindex $left $i] [lindex $right $i] $u]
        set bilinear [expr {\
            (1.0 - $u) * (1.0 - $v) * [lindex $c00 $i] \
            + $u * (1.0 - $v) * [lindex $c10 $i] \
            + (1.0 - $u) * $v * [lindex $c01 $i] \
            + $u * $v * [lindex $c11 $i]\
        }]
        lappend out [expr {$ruledProfiles + $ruledGuides - $bilinear}]
    }

    return $out
}

proc blendPoint {u v} {
    set coons [coonsPoint $u $v]
    set midCoons [coonsPoint 0.5 $v]
    set top [curvePointTop $v]

    set out {}
    for {set i 0} {$i < 3} {incr i} {
        set correction [expr {4.0 * $u * (1.0 - $u) * ([lindex $top $i] - [lindex $midCoons $i])}]
        lappend out [expr {[lindex $coons $i] + $correction}]
    }

    return $out
}

set nbU 25
set nbV 25
set surfacePoints {}
for {set iu 0} {$iu < $nbU} {incr iu} {
    set u [expr {$iu / double($nbU - 1)}]
    for {set iv 0} {$iv < $nbV} {incr iv} {
        set v [expr {$iv / double($nbV - 1)}]
        lappend surfacePoints {*}[blendPoint $u $v]
    }
}

eval surfapp sConnectionSurface $nbU $nbV $surfacePoints
mkface fConnectionSurface sConnectionSurface

### VERIFICATION ###

checkshape topFillet
checkshape fConnectionSurface

if {![batch]} {
    vinit -width 1200 -height 900
    vclear

    vdisplay -dispMode 1 topFillet
    vaspects topFillet -transparency 0.70 -faceBoundaryDraw 1

    vdisplay -dispMode 0 -topmost wOuter wInner eBottom eRight eOuter eLeft eInner
    vaspects wOuter wInner eBottom eRight eOuter eLeft eInner -color RED -width 4

    vdisplay -dispMode 0 -topmost wConnectionMaster wLowerScrew wUpperScrew

    vdisplay -dispMode 0 -topmost \
        $gordonProfileFront $gordonProfileBack \
        $gordonGuideLeft $gordonGuideMiddle $gordonGuideRight
    vaspects \
        $gordonProfileFront $gordonProfileBack \
        $gordonGuideLeft $gordonGuideMiddle $gordonGuideRight \
        -color ORANGE -width 4

    vdisplay -dispMode 1 fConnectionSurface
    vaspects fConnectionSurface -color CYAN -transparency 0.35 -faceBoundaryDraw 1

    vfit
} else {
    save topFillet $outFile
    puts "Wrote $outFile"
}
