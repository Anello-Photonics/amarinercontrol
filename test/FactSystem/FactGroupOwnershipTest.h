#pragma once

#include "UnitTest.h"

class FactGroupOwnershipTest : public UnitTest
{
    Q_OBJECT

private slots:
    void _borrowedObjectsSurviveQmlCollection();
};
