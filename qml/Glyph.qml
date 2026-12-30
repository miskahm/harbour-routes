import QtQuick 2.6
import Sailfish.Silica 1.0
import "Chart.js" as Chart

Canvas {
    id: glyph
    property string symbol
    property color ink: Chart.colors.good
    width: Theme.iconSizeSmall
    height: width
    onSymbolChanged: requestPaint()
    onInkChanged: requestPaint()
    onPaint: {
        var c = getContext("2d")
        c.clearRect(0,0,width,height)
        c.save()
        c.scale(width/24,height/24)
        c.lineWidth = 1.85
        c.strokeStyle = ink
        c.fillStyle = ink
        c.lineJoin = "round"
        c.lineCap = "round"
        function line(a, solid) {
            c.beginPath()
            c.moveTo(a[0],a[1])
            for (var i=2;i<a.length;i+=2) c.lineTo(a[i],a[i+1])
            if (solid) c.fill()
            else c.stroke()
        }
        function circle(x,y,r,solid) {
            c.beginPath()
            c.arc(x,y,r,0,Math.PI*2,false)
            if (solid) c.fill()
            else c.stroke()
        }
        switch(symbol) {
        case "Routes":
            circle(4,18,2.4)
            circle(20,6,2.4)
            c.beginPath(); c.moveTo(6.5,18); c.lineTo(15,18)
            c.bezierCurveTo(19,18,19,12,15,12); c.lineTo(9,12)
            c.bezierCurveTo(5,12,5,6,9,6); c.lineTo(17.5,6); c.stroke()
            break
        case "Run":
            circle(16,3.8,2,true)
            line([4,10,8,6,14,8,17,12,21,10])
            line([13.5,8,10,14,16,16,14,22])
            line([9,16,6.5,19,2,18])
            break
        case "Walk":
            circle(13,3.5,2,true)
            line([5,13,7,9,12,7,11,14,15,17,17,22])
            line([13,8,16,12,20,13]); line([10,16,8,20,5,22])
            break
        case "Ride":
            circle(5.5,16.5,4.2); circle(18.5,16.5,4.2)
            line([5.5,16.5,9,9,16,9,11.5,16.5,5.5,16.5])
            line([11.5,16.5,8,6]); line([6,6,10,6]); line([18.5,16.5,14.5,4,18,4])
            break
        case "Hike":
            line([1,20,10,4,19,20,1,20]); line([13.5,10,16,7,23,20,18,20])
            line([6,11,9,12,11,10,14,12]); break
        case "Progress":
            line([4,20,4,14]); line([11,20,11,10]); line([18,20,18,6])
            line([3,9,10,5,13,6,19,2]); break
        case "Maps":
            line([2,5,8,3,16,6,22,4,22,19,16,21,8,18,2,20,2,5])
            line([8,3,8,18]); line([16,6,16,21]); break
        case "Oura":
            circle(12,12,9.5); circle(12,12,6); break
        case "Sounds":
            line([2,9,6,9,11,5,11,19,6,15,2,15,2,9])
            for (var r=5;r<=10;r+=4) { c.beginPath(); c.arc(11,12,r,-0.8,0.8,false); c.stroke() }
            break
        case "play": line([6,3,21,12,6,21],true); break
        case "pause": c.fillRect(5,4,5,16); c.fillRect(14,4,5,16); break
        case "save": line([3,12,9,18,21,5]); break
        case "next": line([9,5,16,12,9,19]); break
        case "expand":
            line([14,4,20,4,20,10]); line([20,4,14,10])
            line([4,14,4,20,10,20]); line([4,20,10,14]); break
        case "download":
            line([12,3,12,15]); line([7,10,12,15,17,10]); line([3,15,3,20,21,20,21,15]); break
        case "share":
            line([12,16,12,3]); line([7,8,12,3,17,8]); line([4,11,4,21,20,21,20,11]); break
        }
        c.restore()
    }
}
