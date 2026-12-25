
/*
** fractal.c 
** for project : MapMaker  
** using NeXTStep and mach Unix.
** CPSC 414 Assignment No. 4 Project
**  
** Programmed by Bradley Head and Thomas Burkholder 
** December 1990
*/

#include <math.h>
#include <stdlib.h>
#include "pointdata.h"
#include "proj.h"
#include "fractal.h"


  float MinLen = 10*toRADS;	/* set global variable to initial value */
 
 FractValues fvalues;
 /****************************************************/ 
 
 void setFValues(int Fractalize, float H, float StdDev) {	/* set up constants for Fractalizing */
 	fvalues.Fractalize = Fractalize;
	fvalues.H = H;
	fvalues.StdDev = StdDev;
	}
	
float Gauss(void) {	 		/* returns a random number between -0.5 & 0.5  */
					/* with  mean at 0.0 */
float g = 0.0;
int i;

for (i = 1; i <= 23; i++) {
	g += rand() / (RAND_MAX + 1.0);
}
	g = g/23.0 - 0.5; 		/* set mean to 0.0 */
return g;
}


static void Fract(Point a, Point b, float sdev, PointList *plist)
{
/*  this function is used to fractalize
** line segments
*/
float r;
float Len;
Point n;
Len = sqrt((b.x - a.x)*(b.x - a.x) + (b.y - a.y)*(b.y - a.y));	/* compute length between points */
if  (Len  < (MinLen)) { 		/* terminating condition: don't fractalize less than this length */
	addToPointList(plist,&b);	/* add the point to list */
	}
	else {
		sdev = fminf(1.0f, sdev * fvalues.f);		/* scale Sdev by f */
		r = Gauss()*sdev;		/* get gaussian pseudo-random number */
		n.x = 0.5*(a.x + b.x) - r*(b.y - a.y);	/* compute the middle point */
		n.y = 0.5*(a.y + b.y) + r*(b.x - a.x);
		n.pen = DOWN;
		n.pencolour = a.pencolour;
		Fract(a,n,sdev,plist);	/* call Fract on segment between a and n */
		Fract(n,b,sdev,plist);	/* call Fract on segment between b and n */
	}
}


void insertFSegments(PointList *pin, PointList *pout, ProjParam *pparam)  {

/* This function segments the input list either using a parametric 
** insertion technique
** or by fractalizing the line segments of the input list
** the segmented list is returned as the point list pout 
** which can then be plotted
*/
	// Traverse once. Fract already emits the endpoint of each segment.
	MinLen = 10 * toRADS * fmaxf(0.1f, fabsf(pparam->radius));
	fvalues.f = exp((0.5 - fvalues.H) * log(2.0));
	Point *p1, *p2;
	if (!gotoPointInList(pin, 0, &p1)) return;
	addToPointList(pout, p1);
	while (gotoNextPointInList(pin, &p2)) {
		if (p1->pen == UP) {
			addToPointList(pout, p2);
		} else if (fvalues.Fractalize) {
			Fract(*p1, *p2, fvalues.StdDev, pout);
		} else {
			float len = hypotf(p2->x - p1->x, p2->y - p1->y);
			if (len > MinLen) {
				float step = MinLen / len;
				Point p = *p1;
				for (float t = step; t < 1.0f; t += step) {
					p.x = p1->x + (p2->x - p1->x) * t;
					p.y = p1->y + (p2->y - p1->y) * t;
					addToPointList(pout, &p);
				}
			}
			addToPointList(pout, p2);
		}
		p1 = p2;
	}
}
